# frozen_string_literal: true

require "json"
require "openssl"
require "stringio"
require "uri"

module ProtocolCases
  def self.endpoint
    url = ENV.fetch("S3_TEST_ENDPOINT")
    uri = URI.parse(url)
    raise "loopback HTTP endpoint required" unless uri.scheme == "http" && uri.hostname == "127.0.0.1" && !uri.userinfo
    url
  end

  def self.error(code)
    yield
    raise "expected #{code}"
  rescue Aws::S3::Errors::ServiceError => e
    raise "expected #{code}, got #{e.class.name}" unless e.code == code && e.class.name == "Aws::S3::Errors::" + code
    puts JSON.generate([code, e.message, e.context.http_response.status_code])
  end

  def self.common(one, three)
    h = one.head_object(bucket: "orchard", key: "checksums", checksum_mode: "ENABLED")
    puts JSON.generate([h.checksum_crc64nvme, h.checksum_sha256, h.checksum_type, h.parts_count,
                        h.content_length, h.etag, h.version_id, h.metadata, h.last_modified.utc.iso8601])
    attrs = one.get_object_attributes(bucket: "orchard", key: "attributes",
                                      object_attributes: %w[ETag Checksum ObjectParts StorageClass ObjectSize])
    part = attrs.object_parts.parts.first
    raise "missing combined attributes" unless attrs.etag == "joined" && attrs.object_size == 77 && part.size == 77
    puts JSON.generate([attrs.etag, attrs.object_size, attrs.storage_class, attrs.checksum.checksum_sha256,
                        attrs.checksum.checksum_type, attrs.object_parts.total_parts_count, part.part_number, part.checksum_crc64nvme])
    error("Forbidden") { one.head_object(bucket: "orchard", key: "denied") }
    error("PreconditionFailed") { one.head_object(bucket: "orchard", key: "condition") }
    error("NoSuchKey") { one.copy_object(bucket: "orchard", key: "embedded-copy", copy_source: "orchard/source") }
    error("InvalidPart") do
      one.upload_part_copy(bucket: "orchard", key: "embedded-part", part_number: 1, upload_id: "part", copy_source: "orchard/source")
    end
    error("InvalidPartOrder") do
      one.complete_multipart_upload(bucket: "orchard", key: "embedded-complete", upload_id: "part",
                                    multipart_upload: {parts: [{part_number: 1, etag: '"part"'}]})
    end
    error("SlowDown") { one.get_object(bucket: "orchard", key: "once") }
    %w[unavailable throttled disconnect].each do |key|
      r = three.get_object(bucket: "orchard", key: key)
      raise "lost retry response" unless r.body.read == "retried"
      puts JSON.generate([key, r.context.http_response.status_code])
    end
    body = StringIO.new("body\0" * 817)
    r = three.put_object(bucket: "orchard", key: "resend", body: body)
    puts JSON.generate(["upload retry", r.etag])
    plain = one.get_object(bucket: "orchard", key: "plain")
    raise "object contents changed" unless plain.body.read == "<Error><Code>SlowDown</Code></Error>"
    partial = one.delete_objects(bucket: "orchard", delete: {objects: [{key: "a"}, {key: "b"}]})
    puts JSON.generate([partial.deleted.map { |x| [x.key, x.delete_marker, x.delete_marker_version_id] },
                        partial.errors.map { |x| [x.key, x.version_id, x.code, x.message] }])
  end

  def self.download_failures(client, dir)
    target = File.join(dir, "existing")
    File.binwrite(target, "prior bytes")
    failed = false
    begin
      client.get_object(bucket: "orchard", key: "truncated-file", response_target: target)
    rescue Seahorse::Client::NetworkingError
      failed = true
    end
    raise "missing partial file" unless failed && File.binread(target) == "half"

    received = "".b
    begin
      client.get_object(bucket: "orchard", key: "truncated-block") { |chunk| received << chunk }
      raise "partial block download reported success"
    rescue Seahorse::Client::NetworkingError
      raise "delivered bytes repeated" unless received == "half"
    end
    begin
      client.get_object(bucket: "orchard", key: "caller-error") { |_chunk| raise IOError, "caller stopped" }
      raise "lost caller exception"
    rescue Aws::S3::Plugins::NonRetryableStreamingError => error
      raise unless error.original_error.message == "caller stopped"
    end
    begin
      client.get_object(bucket: "orchard", key: "redirect")
      raise "redirect reported success"
    rescue Aws::S3::Errors::ServiceError => e
      raise "lost redirect status" unless e.context.http_response.status_code == 307
    end
    puts JSON.generate(["partial transfers and redirect", "checked"])
  end
end
