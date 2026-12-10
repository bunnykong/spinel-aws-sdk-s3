# frozen_string_literal: true

module Aws
  module Errors
    class UnsupportedConfigurationError < ArgumentError; end
  end

  module S3
    class Profile
      SUPPORTED = %w[region ca_bundle retry_mode max_attempts correct_clock_skew request_checksum_calculation
                     response_checksum_validation ignore_configured_endpoint_urls use_fips_endpoint
                     use_dualstack_endpoint s3_us_east_1_regional_endpoint].freeze

      FILES_LOCK = Mutex.new

      def self.shared_files
        FILES_LOCK.synchronize do
          @shared_files ||= begin
            enabled = !ENV["AWS_SDK_CONFIG_OPT_OUT"]
            default_profile = ENV["AWS_PROFILE"] || "default"
            config = enabled ? sections(ENV["AWS_CONFIG_FILE"] || "~/.aws/config") : {}
            [enabled, config, sections(ENV["AWS_SHARED_CREDENTIALS_FILE"] || "~/.aws/credentials"), default_profile]
          end
        end
      end

      def initialize(options)
        @options = options
        @config_enabled, @sections, key_sections, default_profile = Profile.shared_files
        selected = options[:profile] || default_profile
        @config = @sections.fetch(selected, {})
        @settings = @config.merge(key_sections.fetch(selected, {}))
        # DEFAULT_PROFILE is an alias in the SDK credential chain only.
        identity = options[:profile] || ENV["AWS_PROFILE"] || ENV["AWS_DEFAULT_PROFILE"] || "default"
        @sources = [key_sections.fetch(identity, {}), @sections.fetch(identity, {})]
        (Shapes::PROFILE_KEYS - SUPPORTED).each do |key|
          env_key = key == "endpoint_discovery_enabled" ? "AWS_ENABLE_ENDPOINT_DISCOVERY" : "AWS_" + key.upcase
          unsupported(env_key) if ENV[env_key]
          unsupported(key) if @settings[key]
        end
      end

      def region
        env = ENV["AWS_REGION"] || ENV["AMAZON_REGION"] || ENV["AWS_DEFAULT_REGION"]
        @options[:region] || (env unless env.to_s.empty?) || @settings["region"]
      end

      def setting(key, env_name, default, file_key = key.to_s)
        @options.fetch(key) { ENV[env_name] || @settings[file_key] || default }
      end

      def flag(key, env_name, default = false)
        if @options.key?(key)
          value = @options[key]
          return value if value.nil? || value == true || value == false
          raise ArgumentError, "#{key} must be a boolean"
        end
        value = setting(key, env_name, default).to_s
        if key == :correct_clock_skew && !%w[true false].include?(value)
          raise ArgumentError, "correct_clock_skew must be true or false"
        end
        value = value.downcase if key == :ignore_configured_endpoint_urls
        value == "true"
      end

      def endpoint
        return @options[:endpoint] if @options.key?(:endpoint)
        return nil if flag(:ignore_configured_endpoint_urls, "AWS_IGNORE_CONFIGURED_ENDPOINT_URLS")
        url = ENV["AWS_ENDPOINT_URL_S3"] || ENV["AWS_ENDPOINT_URL"]
        return url if url
        if (name = @config["services"])
          service = @sections["services " + name]
          unsupported("services " + name) unless service
          return service["s3.endpoint_url"] if service["s3.endpoint_url"]
        end
        @config["endpoint_url"]
      end

      def retry_mode
        return @options[:retry_mode] if @options.key?(:retry_mode)
        default = ENV["AWS_NEW_RETRIES_2026"].to_s.downcase == "true" ? "standard" : "legacy"
        value = setting(:retry_mode, "AWS_RETRY_MODE", default)
        raise ArgumentError, "unsupported retry_mode #{value.inspect}" unless %w[legacy standard adaptive].include?(value)
        value
      end

      def max_attempts
        return @options[:max_attempts] if @options.key?(:max_attempts)
        value = setting(:max_attempts, "AWS_MAX_ATTEMPTS", 3).to_i
        raise ArgumentError, "max_attempts must be positive" unless value > 0
        value
      end

      def checksum_policy(name)
        return @options[name] if @options.key?(name)
        value = setting(name, "AWS_" + name.to_s.upcase, "when_supported").downcase
        raise ArgumentError, "unsupported #{name} #{value.inspect}" unless %w[when_supported when_required].include?(value)
        value
      end

      def credentials
        if (object = @options[:credentials])
          raise ArgumentError, "unsupported credentials provider; expected Aws::Credentials" unless object.is_a?(Credentials)
          return object
        end
        pair = Credentials.new(@options[:access_key_id], @options[:secret_access_key], @options[:session_token], account_id: @options[:account_id])
        return pair if pair.set?
        env = Credentials.new(ENV["AWS_ACCESS_KEY_ID"] || ENV["AMAZON_ACCESS_KEY_ID"] || ENV["AWS_ACCESS_KEY"],
                              ENV["AWS_SECRET_ACCESS_KEY"] || ENV["AMAZON_SECRET_ACCESS_KEY"] || ENV["AWS_SECRET_KEY"],
                              ENV["AWS_SESSION_TOKEN"] || ENV["AMAZON_SESSION_TOKEN"], account_id: ENV["AWS_ACCOUNT_ID"])
        if @options[:profile]
          selected = profile_credentials
          return selected if selected
        end
        return env if env.set?
        unsupported("AWS_WEB_IDENTITY_TOKEN_FILE") if ENV["AWS_ROLE_ARN"] && ENV["AWS_WEB_IDENTITY_TOKEN_FILE"]
        selected = profile_credentials
        return selected if selected
        unsupported("container credentials") if ENV["AWS_CONTAINER_CREDENTIALS_FULL_URI"] || ENV["AWS_CONTAINER_CREDENTIALS_RELATIVE_URI"]
        unless ENV["AWS_EC2_METADATA_DISABLED"].to_s.downcase == "true"
          key = %w[ec2_metadata_service_endpoint ec2_metadata_service_endpoint_mode ec2_metadata_v1_disabled].find { |k| @settings[k] }
          unsupported(key || "instance metadata")
        end
        env
      end

      private

      def profile_credentials
        if @config_enabled
          @sources.each do |source|
            if (key = %w[sso_session sso_account_id sso_role_name].find { |k| source[k] })
              unsupported("SSO (#{key})")
            end
            key = %w[role_arn source_profile credential_source].find { |k| source[k] }
            unsupported(key) if key
          end
        end
        @sources.each do |source|
          keys = Credentials.new(source["aws_access_key_id"], source["aws_secret_access_key"],
                                 source["aws_session_token"], account_id: source["aws_account_id"])
          return keys if keys.set?
        end
        if @config_enabled
          %w[login_session credential_process].each { |k| unsupported(k) if @sources.any? { |s| s[k] } }
        end
        nil
      end

      def unsupported(name)
        raise Aws::Errors::UnsupportedConfigurationError, "unsupported AWS configuration: #{name}"
      end

      def self.sections(path)
        result = {}
        section = nil
        group = nil
        File.foreach(File.expand_path(path)) do |raw|
          line = raw.sub(/\s;.*$/, "").chomp
          if (header = line[/\A\[([^\[\]]+)\]\s*(?:#.+)?\z/, 1])
            section = (result[header.sub(/\Aprofile\s+/, "")] ||= {})
            group = nil
          elsif section && (item = /\A(\s*)([^#;=][^=]*?)\s*=(?:\s*(.+?)\s*)?\z/.match(line))
            indent, key, value = item[1], item[2], item[3]
            if indent.empty?
              # The SDK keeps one whitespace character for a padded empty assignment.
              group = value.to_s.strip.empty? ? key : nil
              section[key] = value if value
            elsif group && value
              section[group + "." + key] = value
            end
          end
        end
        result
      rescue Errno::ENOENT, Errno::EACCES
        {}
      end
      private_class_method :sections
    end
  end
end
