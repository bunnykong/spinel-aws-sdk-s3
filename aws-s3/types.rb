# frozen_string_literal: true

require "time"

module Aws
  module S3
    HttpResponse = Struct.new(:status_code, :headers, :body, :root)
    Context = Struct.new(:http_response)

    module Checksums
      NAMES = {
        checksum_crc32: "CRC32", checksum_crc32c: "CRC32C", checksum_crc64nvme: "CRC64NVME",
        checksum_sha1: "SHA1", checksum_sha256: "SHA256", checksum_sha512: "SHA512", checksum_md5: "MD5",
        checksum_xxhash64: "XXHASH64", checksum_xxhash3: "XXHASH3", checksum_xxhash128: "XXHASH128"
      }.freeze

      def self.upload_headers(params)
        headers = {}
        headers["x-amz-sdk-checksum-algorithm"] = params[:checksum_algorithm] if params[:checksum_algorithm]
        NAMES.each { |field, name| headers["x-amz-checksum-" + name.downcase] = params[field] if params[field] }
        headers
      end
    end

    module XML
      def self.text(node, name)
        element = node.elements[name]
        element && (element.text || "")
      end

      def self.time(node, name)
        value = text(node, name)
        # The SDK represents XML timestamps as floating-point epoch seconds.
        value && Time.at(Time.iso8601(value).to_f).utc
      end

      def self.integer(node, name)
        value = text(node, name)
        value && value.to_i
      end
    end

    module Types
      class Checksum
        def initialize(headers)
          @checksums = headers
        end

        def checksum_crc32 = @checksums["x-amz-checksum-crc32"]
        def checksum_crc32c = @checksums["x-amz-checksum-crc32c"]
        def checksum_crc64nvme = @checksums["x-amz-checksum-crc64nvme"]
        def checksum_sha1 = @checksums["x-amz-checksum-sha1"]
        def checksum_sha256 = @checksums["x-amz-checksum-sha256"]
        def checksum_sha512 = @checksums["x-amz-checksum-sha512"]
        def checksum_md5 = @checksums["x-amz-checksum-md5"]
        def checksum_xxhash64 = @checksums["x-amz-checksum-xxhash64"]
        def checksum_xxhash3 = @checksums["x-amz-checksum-xxhash3"]
        def checksum_xxhash128 = @checksums["x-amz-checksum-xxhash128"]
        def checksum_type = @checksums["x-amz-checksum-type"]

        def self.xml_headers(node)
          values = {}
          node.elements.each do |child|
            if child.name.start_with?("Checksum")
              values["x-amz-checksum-" + child.name[8..].downcase] = child.text
            end
          end
          values
        end
      end

      class Result < Checksum
        attr_reader :context

        def initialize(response)
          @headers = response.headers
          super(@headers)
          @context = Context.new(response)
        end

        def etag = @headers["etag"]
        def version_id = @headers["x-amz-version-id"]
        def last_modified = @headers["last-modified"] && Time.httpdate(@headers["last-modified"])
      end

      class HeadObjectOutput < Result
        def content_length = @headers["content-length"]&.to_i
        def content_type = @headers["content-type"]
        def parts_count = @headers["x-amz-mp-parts-count"]&.to_i

        def metadata
          result = {}
          @headers.each { |k, v| result[k[11..]] = v if k.start_with?("x-amz-meta-") }
          result
        end
      end

      class GetObjectOutput < HeadObjectOutput
        def body = @context.http_response.body
      end

      class PutObjectOutput < Result; end
      class DeleteObjectOutput < Result; end

      class CopyObjectResult < Checksum
        attr_reader :etag, :last_modified

        def initialize(node)
          super(Checksum.xml_headers(node))
          @etag = XML.text(node, "ETag")
          @last_modified = XML.time(node, "LastModified")
        end
      end

      class CopyObjectOutput < Result
        def copy_object_result = CopyObjectResult.new(@context.http_response.root)
      end

      Object = Struct.new(:key, :size, :etag, :last_modified)

      class ListObjectsV2Output < Result
        def contents
          entries = []
          @context.http_response.root.elements.each("Contents") do |node|
            entries << Object.new(XML.text(node, "Key"), XML.integer(node, "Size"), XML.text(node, "ETag"),
                                  XML.time(node, "LastModified"))
          end
          entries
        end

        def is_truncated = XML.text(@context.http_response.root, "IsTruncated") == "true"
        def next_continuation_token = XML.text(@context.http_response.root, "NextContinuationToken")
      end
    end
  end
end
