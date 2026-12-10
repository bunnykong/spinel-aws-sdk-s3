# frozen_string_literal: true

require "json"
require "openssl"
require "base64"
require "time"
require "uri"

module Scenarios
  def self.check(label, condition)
    raise "failed: #{label}" unless condition
  end

  def self.row(label, values)
    puts JSON.generate([label, values])
  end

  def self.loopback!(endpoint)
    uri = URI.parse(endpoint)
    check("local oracle endpoint", %w[localhost 127.0.0.1].include?(uri.hostname) && uri.scheme == "https" && !uri.userinfo)
  end

  def self.status(response)
    response.context.http_response.status_code
  end

  def self.failure(code)
    yield
    raise "expected S3 error #{code}"
  rescue Aws::S3::Errors::ServiceError => err
    check("service code", err.code == code)
    check("error class", err.class.name == "Aws::S3::Errors::" + code)
    row("error", [err.class.name, err.code, err.message, err.context.http_response.status_code])
  end

  def self.bucket = ENV.fetch("S3_BUCKET")
  def self.key = "records/draft + é.bin"
  def self.version = ENV.fetch("S3_VERSION")
  def self.etag = ENV.fetch("S3_ETAG")
  def self.small = (0..255).to_a.pack("C*") * 4

  def self.checksums(r)
    [r.checksum_crc32, r.checksum_crc32c, r.checksum_crc64nvme, r.checksum_sha1, r.checksum_sha256,
     r.checksum_sha512, r.checksum_md5, r.checksum_xxhash64, r.checksum_xxhash3, r.checksum_xxhash128]
  end

  def self.xml_time(r, value)
    body = r.context.http_response.body
    body.rewind
    raw = body.read
    match = raw.match(/<LastModified>([^<]+)<\/LastModified>/)
    check("parsed timestamp matches XML", match && Time.at(Time.iso8601(match[1]).to_f).utc.iso8601(9) == value.utc.iso8601(9))
  end

  def self.fields(r)
    [status(r), r.content_length, r.etag, r.version_id, r.checksum_crc64nvme, r.checksum_sha256,
     r.checksum_type, r.parts_count, r.last_modified.utc.iso8601, r.content_type, r.metadata.sort]
  end

  def self.fetch_signed(url, method, headers, body)
    uri = URI.parse(url)
    check("presign destination", uri.hostname == "localhost" && uri.scheme == "https")
    http = Net::HTTP.new(uri.hostname, uri.port, nil)
    http.use_ssl = true
    http.verify_mode = OpenSSL::SSL::VERIFY_PEER
    store = OpenSSL::X509::Store.new
    store.add_cert(OpenSSL::X509::Certificate.new(File.read(ENV.fetch("AWS_CA_BUNDLE"))))
    http.cert_store = store
    req = method == "GET" ? Net::HTTP::Get.new(uri.request_uri) : Net::HTTP::Put.new(uri.request_uri)
    headers.each { |k, v| req[k] = v }
    req.body = body if method == "PUT"
    result = http.request(req)
    check("presigned #{method} accepted (#{result.code})", result.code == "200")
    result
  end

  def self.source
    bucket + "/records/draft%20%2B%20%C3%A9.bin?versionId=" + version
  end
end
