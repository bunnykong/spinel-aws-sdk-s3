# frozen_string_literal: true

module Aws
  module S3
    class Client
      attr_reader :signer

      def initialize(region: ENV["AWS_REGION"], credentials: nil, access_key_id: nil, secret_access_key: nil,
                     session_token: nil, endpoint: nil, force_path_style: false, max_attempts: 3, retry_mode: "standard",
                     http_open_timeout: 15, http_read_timeout: 60, follow_redirects: false, ssl_ca_bundle: nil)
        raise ArgumentError, "region is required" if region.to_s.empty?
        creds = credentials || Credentials.new(access_key_id || ENV["AWS_ACCESS_KEY_ID"],
                                                secret_access_key || ENV["AWS_SECRET_ACCESS_KEY"],
                                                session_token || ENV["AWS_SESSION_TOKEN"])
        raise ArgumentError, "static S3 credentials are required" unless creds.set?
        raise ArgumentError, "max_attempts must be positive" unless max_attempts.is_a?(Integer) && max_attempts >= 1
        raise ArgumentError, "unknown retry mode" unless %w[legacy standard adaptive].include?(retry_mode)
        @signer = Signer.new(region, creds)
        @path_style = force_path_style || !endpoint.nil?
        host = region == "us-east-1" ? "s3.amazonaws.com" : "s3.#{region}.amazonaws.com"
        @endpoint = URI.parse(endpoint ? endpoint.to_s : "https://" + host)
        unless %w[http https].include?(@endpoint.scheme) && @endpoint.host && !@endpoint.userinfo && !@endpoint.query && !@endpoint.fragment
          raise ArgumentError, "endpoint must be an absolute HTTP(S) URL"
        end
        @transport = Transport.new(@signer, http_open_timeout, http_read_timeout, max_attempts,
                                   ssl_ca_bundle || ENV["AWS_CA_BUNDLE"])
      end

      def object_address(bucket, key = nil)
        raise ArgumentError, "bucket is required" if bucket.to_s.empty? || bucket.include?("/")
        raise ArgumentError, "key must have at least one byte" if key == ""
        host = @endpoint.host
        path = @endpoint.path.sub(%r{/\z}, "")
        if @path_style || bucket.include?(".") || !bucket.match?(/\A[a-z0-9][a-z0-9-]+[a-z0-9]\z/)
          path += "/" + Signer.escape(bucket)
        else
          host = bucket + "." + host
        end
        path += "/" + Signer.escape(key).gsub("%2F", "/") if key
        host += ":" + @endpoint.port.to_s if @endpoint.port != @endpoint.default_port
        @endpoint.scheme + "://" + host + (path.empty? ? "/" : path)
      end

      def head_object(bucket:, key:, version_id: nil, part_number: nil, if_match: nil, checksum_mode: nil)
        pairs = []
        pairs << ["versionId", version_id] if version_id
        pairs << ["partNumber", part_number.to_s] if part_number
        headers = {}
        headers["if-match"] = if_match if if_match
        headers["x-amz-checksum-mode"] = checksum_mode if checksum_mode
        Types::HeadObjectOutput.new(@transport.request("HEAD", object_address(bucket, key), pairs, headers, "", false))
      end

      def get_object(bucket:, key:, version_id: nil, range: nil, if_match: nil, response_target: nil, &block)
        pairs = []
        pairs << ["versionId", version_id] if version_id
        headers = {}
        headers["range"] = range if range
        headers["if-match"] = if_match if if_match
        wire = @transport.request("GET", object_address(bucket, key), pairs, headers, "", false, response_target, &block)
        Types::GetObjectOutput.new(wire)
      end

      def put_object(bucket:, key:, body: "", content_type: "application/octet-stream", cache_control: nil, metadata: {},
                     server_side_encryption: nil, checksum_sha256: nil, if_none_match: nil, if_match: nil)
        headers = {"content-type" => content_type}
        headers["cache-control"] = cache_control if cache_control
        headers["x-amz-server-side-encryption"] = server_side_encryption if server_side_encryption
        headers["x-amz-checksum-sha256"] = checksum_sha256 if checksum_sha256
        headers["if-none-match"] = if_none_match if if_none_match
        headers["if-match"] = if_match if if_match
        metadata.each { |k, v| headers["x-amz-meta-" + k.downcase] = v }
        Types::PutObjectOutput.new(@transport.request("PUT", object_address(bucket, key), [], headers, body, false))
      end

      def delete_object(bucket:, key:, version_id: nil)
        pairs = []
        pairs << ["versionId", version_id] if version_id
        Types::DeleteObjectOutput.new(@transport.request("DELETE", object_address(bucket, key), pairs, {}, "", false))
      end

      def copy_object(bucket:, key:, copy_source:, copy_source_if_match: nil, metadata_directive: nil,
                      tagging_directive: nil, tagging: nil, checksum_algorithm: nil, if_match: nil, content_type: nil)
        headers = {"x-amz-copy-source" => copy_source}
        headers["x-amz-copy-source-if-match"] = copy_source_if_match if copy_source_if_match
        headers["x-amz-metadata-directive"] = metadata_directive if metadata_directive
        headers["x-amz-tagging-directive"] = tagging_directive if tagging_directive
        headers["x-amz-tagging"] = tagging if tagging
        headers["x-amz-checksum-algorithm"] = checksum_algorithm if checksum_algorithm
        headers["if-match"] = if_match if if_match
        headers["content-type"] = content_type if content_type
        Types::CopyObjectOutput.new(@transport.request("PUT", object_address(bucket, key), [], headers, "", true))
      end

      def list_objects_v2(bucket:, prefix: nil, continuation_token: nil, max_keys: nil)
        pairs = [["list-type", "2"]]
        pairs << ["prefix", prefix] if prefix
        pairs << ["continuation-token", continuation_token] if continuation_token
        pairs << ["max-keys", max_keys.to_s] if max_keys
        Types::ListObjectsV2Output.new(@transport.request("GET", object_address(bucket), pairs, {}, "", true))
      end
    end
  end
end
