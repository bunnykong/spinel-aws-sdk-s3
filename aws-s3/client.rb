# frozen_string_literal: true

module Aws
  module S3
    class Client
      attr_reader :signer

      def initialize(options = {})
        validate(options, %i[region credentials access_key_id secret_access_key session_token endpoint force_path_style
                             max_attempts retry_mode http_open_timeout http_read_timeout follow_redirects ssl_ca_bundle])
        region = options[:region] || ENV["AWS_REGION"]
        raise ArgumentError, "region is required" if region.to_s.empty?
        creds = options[:credentials]
        creds ||= if options[:access_key_id] || options[:secret_access_key]
                    Credentials.new(options[:access_key_id], options[:secret_access_key], options[:session_token])
                  else
                    Credentials.new(ENV["AWS_ACCESS_KEY_ID"], ENV["AWS_SECRET_ACCESS_KEY"], ENV["AWS_SESSION_TOKEN"])
                  end
        raise ArgumentError, "static S3 credentials are required" unless creds.set?
        attempts = options.fetch(:max_attempts, 3)
        raise ArgumentError, "max_attempts must be positive" unless attempts.is_a?(Integer) && attempts >= 1
        raise ArgumentError, "unknown retry mode" unless %w[legacy standard adaptive].include?(options.fetch(:retry_mode, "standard"))
        region = "us-east-1" if region == "aws-global"
        @signer = Signer.new(region, creds)
        endpoint = options[:endpoint]
        @path_style = options[:force_path_style] || !endpoint.nil?
        @endpoint = URI.parse(endpoint ? endpoint.to_s : "https://" + regional_host(region))
        unless %w[http https].include?(@endpoint.scheme) && @endpoint.host && !@endpoint.userinfo && !@endpoint.query && !@endpoint.fragment
          raise ArgumentError, "endpoint must be an absolute HTTP(S) URL"
        end
        @transport = Transport.new(@signer, options.fetch(:http_open_timeout, 15), options.fetch(:http_read_timeout, 60),
                                   attempts, options[:ssl_ca_bundle] || ENV["AWS_CA_BUNDLE"])
      end

      def inspect = "#<Aws::S3::Client>"

      def object_address(bucket, key = nil)
        raise ArgumentError, "bucket is required" if bucket.to_s.empty? || bucket.include?("/")
        raise ArgumentError, "key must have at least one byte" if key == ""
        host = @endpoint.host
        path = @endpoint.path.sub(%r{/\z}, "")
        if @path_style || !bucket.match?(/\A[a-z0-9][a-z0-9-]{1,61}[a-z0-9]\z/)
          path += "/" + Signer.escape(bucket)
        else
          host = bucket + "." + host
        end
        path += "/" + Signer.escape(key).gsub("%2F", "/") if key
        host += ":" + @endpoint.port.to_s if @endpoint.port != @endpoint.default_port
        @endpoint.scheme + "://" + host + (path.empty? ? "/" : path)
      end

      def head_object(params = {})
        validate(params, %i[bucket key version_id part_number if_match checksum_mode])
        pairs = query_fields(params, version_id: "versionId", part_number: "partNumber")
        headers = header_fields(params, if_match: "if-match", checksum_mode: "x-amz-checksum-mode")
        Types::HeadObjectOutput.new(@transport.request("HEAD", target(params), pairs, headers, "", false))
      end

      def get_object(params = {}, &block)
        validate(params, %i[bucket key version_id range if_match response_target])
        pairs = query_fields(params, version_id: "versionId")
        headers = header_fields(params, range: "range", if_match: "if-match")
        wire = @transport.request("GET", target(params), pairs, headers, "", false, params[:response_target], &block)
        Types::GetObjectOutput.new(wire)
      end

      def put_object(params = {})
        validate(params, %i[bucket key body content_type cache_control metadata server_side_encryption
                            checksum_algorithm if_none_match if_match] + Checksums::NAMES.keys)
        headers = header_fields(params, cache_control: "cache-control", server_side_encryption: "x-amz-server-side-encryption",
                                if_match: "if-match", if_none_match: "if-none-match")
        headers["content-type"] = params[:content_type] || "application/octet-stream"
        headers.merge!(Checksums.upload_headers(params))
        (params[:metadata] || {}).each { |k, v| headers["x-amz-meta-" + k.downcase] = v }
        Types::PutObjectOutput.new(@transport.request("PUT", target(params), [], headers, params.fetch(:body, ""), false))
      end

      def delete_object(params = {})
        validate(params, %i[bucket key version_id])
        pairs = query_fields(params, version_id: "versionId")
        Types::DeleteObjectOutput.new(@transport.request("DELETE", target(params), pairs, {}, "", false))
      end

      def copy_object(params = {})
        validate(params, %i[bucket key copy_source copy_source_if_match metadata_directive tagging_directive tagging
                            checksum_algorithm if_match content_type])
        headers = header_fields(params, copy_source_if_match: "x-amz-copy-source-if-match", metadata_directive: "x-amz-metadata-directive",
                                tagging_directive: "x-amz-tagging-directive", tagging: "x-amz-tagging", if_match: "if-match",
                                content_type: "content-type", checksum_algorithm: "x-amz-checksum-algorithm")
        headers["x-amz-copy-source"] = params.fetch(:copy_source)
        Types::CopyObjectOutput.new(@transport.request("PUT", target(params), [], headers, "", true))
      end

      def list_objects_v2(params = {})
        validate(params, %i[bucket prefix continuation_token max_keys])
        pairs = [["list-type", "2"]] + query_fields(params, prefix: "prefix", max_keys: "max-keys")
        pairs << ["continuation-token", params[:continuation_token]] if params[:continuation_token]
        Types::ListObjectsV2Output.new(@transport.request("GET", object_address(params.fetch(:bucket)), pairs, {}, "", true))
      end

      private

      def regional_host(region)
        return "s3.amazonaws.com" if region == "us-east-1"
        suffix = case region
                 when /\A(cn-|aws-cn-)/ then "amazonaws.com.cn"
                 when /\A(us-isob-|aws-iso-b-)/ then "sc2s.sgov.gov"
                 when /\A(eu-isoe-|aws-iso-e-)/ then "cloud.adc-e.uk"
                 when /\A(us-isof-|aws-iso-f-)/ then "csp.hci.ic.gov"
                 when /\A(us-iso-|aws-iso-)/ then "c2s.ic.gov"
                 when /\Aeusc-/ then "amazonaws.eu"
                 else "amazonaws.com"
                 end
        "s3.#{region}.#{suffix}"
      end

      def validate(params, allowed)
        params.each_key { |name| raise ArgumentError, "unexpected option #{name.inspect}" unless allowed.include?(name) }
      end

      def target(params)
        key = params.fetch(:key)
        raise ArgumentError, "key is required" if key.nil?
        object_address(params.fetch(:bucket), key)
      end

      def header_fields(params, names)
        headers = {}
        names.each { |field, name| headers[name] = params[field].to_s unless params[field].nil? }
        headers
      end

      def query_fields(params, names)
        header_fields(params, names).to_a
      end

    end
  end
end
