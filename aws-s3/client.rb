# frozen_string_literal: true

require_relative "profile"

module Aws
  module S3
    Config = Struct.new(:region, :credentials, :endpoint, :force_path_style, :retry_mode,
                        :max_attempts, :retry_limit, :http_open_timeout, :http_read_timeout, :follow_redirects, :ssl_ca_bundle, :use_accelerate_endpoint,
                        :use_dualstack_endpoint, :use_fips_endpoint, :request_checksum_calculation, :response_checksum_validation,
                        :s3_us_east_1_regional_endpoint, :correct_clock_skew)

    class Resource
      def initialize(*)
        raise ArgumentError, "unsupported Aws::S3::Resource API"
      end
    end

    class TransferManager
      def initialize(*)
        raise ArgumentError, "unsupported Aws::S3::TransferManager API"
      end
    end

    class Client
      attr_reader :signer, :config

      def initialize(options = {})
        allowed = %i[region credentials access_key_id secret_access_key session_token endpoint force_path_style
                     max_attempts retry_limit retry_mode http_open_timeout http_read_timeout follow_redirects ssl_ca_bundle
                     use_accelerate_endpoint use_dualstack_endpoint use_fips_endpoint request_checksum_calculation response_checksum_validation
                     s3_us_east_1_regional_endpoint profile ignore_configured_endpoint_urls correct_clock_skew]
        options.each_key { |k| raise ArgumentError, "unsupported client option #{k.inspect}" unless allowed.include?(k) }
        profile = Profile.new(options)
        region = profile.region
        raise Aws::Errors::MissingRegionError, "missing region" if region.to_s.empty?
        creds = profile.credentials
        endpoint = profile.endpoint
        @custom_endpoint = !endpoint.nil?
        alias_region = !options.key?(:endpoint) && (region.start_with?("fips-") || region.end_with?("-fips"))
        config_region = alias_region ? region.sub(/\Afips-/, "").sub(/-fips\z/, "") : region
        signing_region = config_region == "aws-global" ? "us-east-1" : config_region
        @signer = Signer.new(signing_region, creds)
        fips = profile.flag(:use_fips_endpoint, "AWS_USE_FIPS_ENDPOINT") || alias_region
        east = profile.setting(:s3_us_east_1_regional_endpoint, "AWS_S3_US_EAST_1_REGIONAL_ENDPOINT", "legacy")
        unless options.key?(:s3_us_east_1_regional_endpoint) || %w[legacy regional].include?(east)
          raise ArgumentError, "s3_us_east_1_regional_endpoint must be legacy or regional"
        end
        uri = URI.parse(@custom_endpoint ? endpoint.to_s : "https://" + regional_host(signing_region, fips, false, east))
        unless %w[http https].include?(uri.scheme) && uri.host && !uri.userinfo && !uri.query && !uri.fragment
          raise ArgumentError, "endpoint must be an absolute HTTP(S) URL"
        end
        @config = Config.new(config_region, creds, uri, options.fetch(:force_path_style, false),
                             options.fetch(:retry_mode) { environment_retry_mode },
                             options.fetch(:max_attempts) { environment_attempts },
                             options.fetch(:retry_limit, 3), options.fetch(:http_open_timeout, 15),
                             options.fetch(:http_read_timeout, 60), options.fetch(:follow_redirects, true),
                             options[:ssl_ca_bundle] || ENV["AWS_CA_BUNDLE"], options[:use_accelerate_endpoint] || false,
                             profile.flag(:use_dualstack_endpoint, "AWS_USE_DUALSTACK_ENDPOINT"), fips,
                             checksum_setting(options, :request_checksum_calculation, "when_required"),
                             checksum_setting(options, :response_checksum_validation, "when_supported"),
                             east, profile.flag(:correct_clock_skew, "AWS_CORRECT_CLOCK_SKEW", true))
        @transport = Transport.new(@signer, @config)
      end

      def inspect = "#<Aws::S3::Client>"

      def request_address(request, virtual = false, secure = true, resolve_bucket = true)
        if @config.endpoint.scheme != "https" && request.headers.keys.any? { |k| k.end_with?("customer-key") }
          raise ArgumentError, "S3 customer encryption keys require an HTTPS endpoint"
        end
        object_address(request.params[:bucket], request.params[:key], virtual, secure, request.endpoint_options, resolve_bucket)
      end

      def object_address(bucket, key = nil, virtual = false, secure = true, options = {}, resolve_bucket = true)
        raise ArgumentError, "bucket is required" if !bucket.is_a?(String) || bucket.empty?
        raise ArgumentError, "key must have at least one byte" if key == ""
        if bucket.start_with?("arn:") || bucket.end_with?("--x-s3", ".mrap", "--ol-s3")
          raise ArgumentError, "unsupported S3 bucket endpoint #{bucket.inspect}"
        end
        raise ArgumentError, "bucket name contains a slash" if bucket.include?("/")
        uri = @config.endpoint
        accelerate = resolve_bucket && options.fetch(:use_accelerate_endpoint, @config.use_accelerate_endpoint)
        dual = resolve_bucket && options.fetch(:use_dualstack_endpoint, @config.use_dualstack_endpoint)
        if resolve_bucket && @custom_endpoint && (accelerate || dual || @config.use_fips_endpoint)
          raise ArgumentError, "custom endpoint cannot be combined with S3 Accelerate, dual-stack or FIPS"
        end
        host = uri.host
        if accelerate
          if @config.use_fips_endpoint || @config.force_path_style || !virtual_bucket?(bucket, uri) || !host.end_with?("amazonaws.com")
            raise ArgumentError, "unsupported region or addressing for S3 Accelerate"
          end
          host = dual ? "s3-accelerate.dualstack.amazonaws.com" : "s3-accelerate.amazonaws.com"
        elsif dual
          host = regional_host(@signer.region, @config.use_fips_endpoint, true)
        end
        scheme = @custom_endpoint || secure ? uri.scheme : "http"
        path = uri.path.sub(%r{/\z}, "")
        if virtual
          host = bucket
        elsif resolve_bucket
          if !@config.force_path_style && virtual_bucket?(bucket, uri)
            host = bucket + "." + host
          else
            path += "/" + Signer.escape(bucket)
          end
        end
        path += "/" + Signer.escape(key).gsub("%2F", "/") if key
        host += ":" + uri.port.to_s if uri.port != uri.default_port
        scheme + "://" + host + (path.empty? ? "/" : path)
      end

      def call(operation, input, &block)
        if operation == :get_object && input.is_a?(Hash) && input.key?(:response_target)
          target = input[:response_target]
          input = input.reject { |k, _| k == :response_target }
        end
        request = Request.new(operation, input, false, @config)
        params = request.params
        address = request_address(request)
        context = Context.new(nil, params, operation, self, 0)
        wire = @transport.request(request, address, context, target, &block)
        data = Results.decode(request.model, wire, params)
        Seahorse::Client::Response.build(data, context, request.model)
      end

      private

      def checksum_setting(options, name, default)
        return options[name] if options.key?(name)
        value = (ENV["AWS_" + name.to_s.upcase] || default).downcase
        raise ArgumentError, "unsupported #{name} #{value.inspect}" unless %w[when_supported when_required].include?(value)
        value
      end

      def environment_retry_mode
        mode = ENV["AWS_RETRY_MODE"] || (ENV["AWS_NEW_RETRIES_2026"].to_s.downcase == "true" ? "standard" : "legacy")
        raise ArgumentError, "unsupported AWS_RETRY_MODE #{mode.inspect}" unless %w[legacy standard adaptive].include?(mode)
        mode
      end

      def environment_attempts
        return 3 unless ENV["AWS_MAX_ATTEMPTS"]
        value = ENV["AWS_MAX_ATTEMPTS"].to_i
        raise ArgumentError, "AWS_MAX_ATTEMPTS must be positive" unless value > 0
        value
      end

      def virtual_bucket?(bucket, uri)
        labels = bucket.split(".", -1)
        return false unless labels.all? { |label| label.bytesize.between?(3, 63) && label.match?(/\A[a-z0-9][a-z0-9-]*[a-z0-9]\z/) }
        return uri.scheme == "http" if labels.size > 1
        !uri.hostname.match?(/\A\d+\.\d+\.\d+\.\d+\z/) && !uri.hostname.include?(":")
      end

      def regional_host(region, fips, dual = false, east = "legacy")
        unless fips || dual
          return "s3.amazonaws.com" if region == "us-east-1" && east == "legacy"
          return Shapes::LEGACY_FIPS_HOSTS[region] if Shapes::LEGACY_FIPS_HOSTS.key?(region)
        end
        suffix = case region
                 when /\A(cn-|aws-cn-)/ then "amazonaws.com.cn"
                 when /\A(us-isob-|aws-iso-b-)/ then "sc2s.sgov.gov"
                 when /\A(eu-isoe-|aws-iso-e-)/ then "cloud.adc-e.uk"
                 when /\A(us-isof-|aws-iso-f-)/ then "csp.hci.ic.gov"
                 when /\A(us-iso-|aws-iso-)/ then "c2s.ic.gov"
                 when /\Aeusc-/ then "amazonaws.eu"
                 else "amazonaws.com"
                 end
        service = fips ? "s3-fips" : "s3"
        service += ".dualstack" if dual
        "#{service}.#{region}.#{suffix}"
      end
    end
  end
end
