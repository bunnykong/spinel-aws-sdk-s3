# frozen_string_literal: true

module Aws
  module S3
    class Presigner
      def initialize(client:)
        @client = client
      end

      def presigned_url(operation, params = {})
        build(operation, params, false)[0]
      end

      def presigned_request(operation, params = {})
        build(operation, params, true)
      end

      private

      def build(operation, params, return_headers)
        address = @client.object_address(params.fetch(:bucket), params.fetch(:key))
        uri = URI.parse(address)
        pairs = []
        headers = {}
        method = case operation
                 when :get_object
                   pairs << ["response-content-disposition", params[:response_content_disposition]] if params[:response_content_disposition]
                   pairs << ["response-content-type", params[:response_content_type]] if params[:response_content_type]
                   pairs << ["versionId", params[:version_id]] if params[:version_id]
                   "GET"
                 when :put_object
                   headers["x-amz-checksum-sha256"] = params[:checksum_sha256] if params[:checksum_sha256]
                   if params[:metadata]
                     params[:metadata].each { |k, v| headers["x-amz-meta-" + k.downcase] = v }
                   end
                   headers["x-amz-server-side-encryption"] = params[:server_side_encryption] if params[:server_side_encryption]
                   "PUT"
                 when :upload_part
                   pairs << ["partNumber", params.fetch(:part_number).to_s]
                   pairs << ["uploadId", params.fetch(:upload_id)]
                   if params[:checksum_algorithm]
                     headers["x-amz-sdk-checksum-algorithm"] = params[:checksum_algorithm]
                   end
                   "PUT"
                 else raise ArgumentError, "unsupported presign operation"
                 end
        unless return_headers
          headers.each { |k, v| pairs << [k, v] }
          headers = {}
        end
        host = uri.host
        host += ":" + uri.port.to_s if uri.port != uri.default_port
        signed = headers.merge("host" => host)
        signed["content-type"] = params[:content_type] if operation == :put_object && params[:content_type]
        qs = @client.signer.presign(method, uri.path, pairs, signed, params.fetch(:expires_in, 900), params.fetch(:time, Time.now))
        [address + "?" + qs, headers]
      end
    end
  end
end
