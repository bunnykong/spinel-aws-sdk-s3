# frozen_string_literal: true

module Aws
  module S3
    module Types
      class CreateMultipartUploadOutput < XMLResult
        def upload_id = XML.text(root, "UploadId")
      end

      class UploadPartOutput < Result; end
      class CopyPartResult < CopyObjectResult; end

      class UploadPartCopyOutput < XMLResult
        def copy_part_result = CopyPartResult.new(root)
      end

      class CompleteMultipartUploadOutput < XMLResult
        def initialize(response)
          super
          @checksums = Checksum.xml_headers(root)
        end

        def etag = XML.text(root, "ETag")
        def location = XML.text(root, "Location")
        def key = XML.text(root, "Key")
        def bucket = XML.text(root, "Bucket")
      end

      class AbortMultipartUploadOutput < Result; end
    end

    class Client
      def create_multipart_upload(params = {})
        validate(params, %i[bucket key content_type checksum_algorithm checksum_type])
        headers = header_fields(params, content_type: "content-type", checksum_algorithm: "x-amz-checksum-algorithm",
                                checksum_type: "x-amz-checksum-type")
        wire = @transport.request("POST", target(params), [["uploads", ""]], headers, "", true)
        Types::CreateMultipartUploadOutput.new(wire)
      end

      def upload_part(params = {})
        validate(params, %i[bucket key part_number upload_id body checksum_algorithm] + Checksums::NAMES.keys)
        headers = Checksums.upload_headers(params)
        headers["content-type"] = "application/octet-stream"
        pairs = [["partNumber", params.fetch(:part_number).to_s], ["uploadId", params.fetch(:upload_id)]]
        Types::UploadPartOutput.new(@transport.request("PUT", target(params), pairs, headers, params.fetch(:body, ""), false))
      end

      def upload_part_copy(params = {})
        validate(params, %i[bucket key part_number upload_id copy_source copy_source_range copy_source_if_match])
        headers = header_fields(params, copy_source_range: "x-amz-copy-source-range",
                                copy_source_if_match: "x-amz-copy-source-if-match")
        headers["x-amz-copy-source"] = params.fetch(:copy_source)
        pairs = [["partNumber", params.fetch(:part_number).to_s], ["uploadId", params.fetch(:upload_id)]]
        Types::UploadPartCopyOutput.new(@transport.request("PUT", target(params), pairs, headers, "", true))
      end

      def complete_multipart_upload(params = {})
        validate(params, %i[bucket key upload_id multipart_upload checksum_type mpu_object_size if_match])
        parts = params.fetch(:multipart_upload).fetch(:parts).map do |part|
          fields = XML.element("ETag", part[:etag])
          Checksums::NAMES.each { |field, name| fields += XML.element("Checksum" + name, part[field]) if part[field] }
          "<Part>" + fields + XML.element("PartNumber", part.fetch(:part_number)) + "</Part>"
        end
        body = XML.document("CompleteMultipartUpload", parts.join)
        headers = header_fields(params, checksum_type: "x-amz-checksum-type", mpu_object_size: "x-amz-mp-object-size",
                                if_match: "if-match")
        headers["content-type"] = "application/xml"
        wire = @transport.request("POST", target(params), [["uploadId", params.fetch(:upload_id)]], headers, body, true)
        Types::CompleteMultipartUploadOutput.new(wire)
      end

      def abort_multipart_upload(params = {})
        validate(params, %i[bucket key upload_id])
        wire = @transport.request("DELETE", target(params), [["uploadId", params.fetch(:upload_id)]], {}, "", false)
        Types::AbortMultipartUploadOutput.new(wire)
      end
    end
  end
end
