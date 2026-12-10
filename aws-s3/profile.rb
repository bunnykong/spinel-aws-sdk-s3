# frozen_string_literal: true

module Aws
  module Errors
    class UnsupportedConfigurationError < ArgumentError; end
  end

  module S3
    class Profile
      def initialize(options)
        @options = options
        name = options[:profile] || ENV["AWS_PROFILE"] || "default"
        config_file = ENV["AWS_CONFIG_FILE"] || File.expand_path("~/.aws/config")
        credentials_file = ENV["AWS_SHARED_CREDENTIALS_FILE"] || File.expand_path("~/.aws/credentials")
        @sections = ENV["AWS_SDK_CONFIG_OPT_OUT"] ? {} : sections(config_file)
        @config = @sections.fetch("profile " + name, {})
        @keys = sections(credentials_file).fetch("profile " + name, {})
        @settings = @config.merge(@keys)
      end

      def region
        @options[:region] || ENV["AWS_REGION"] || ENV["AMAZON_REGION"] || ENV["AWS_DEFAULT_REGION"] || @settings["region"]
      end

      def setting(key, env_name, default)
        @options.fetch(key) { ENV[env_name] || @settings[key.to_s] || default }
      end

      def flag(key, env_name, default = false)
        if @options.key?(key)
          value = @options[key]
          return value if value.nil? || value == true || value == false
          raise ArgumentError, "#{key} must be a boolean"
        end
        value = setting(key, env_name, default)
        value == true || value == "true"
      end

      def endpoint
        return @options[:endpoint] if @options.key?(:endpoint)
        return nil if flag(:ignore_configured_endpoint_urls, "AWS_IGNORE_CONFIGURED_ENDPOINT_URLS")
        url = ENV["AWS_ENDPOINT_URL_S3"] || ENV["AWS_ENDPOINT_URL"]
        return url if url
        services = @config["services"]
        if services
          service = @sections["services " + services]
          unsupported("services " + services) if !service || service.key?("s3.endpoint_url")
        end
        @config["endpoint_url"]
      end

      def credentials
        object = @options[:credentials]
        if object
          raise ArgumentError, "unsupported credentials provider; expected Aws::Credentials" unless object.is_a?(Credentials)
          return object
        end
        pair = Credentials.new(@options[:access_key_id], @options[:secret_access_key], @options[:session_token])
        return pair if pair.set?
        from_env = Credentials.new(ENV["AWS_ACCESS_KEY_ID"], ENV["AWS_SECRET_ACCESS_KEY"], ENV["AWS_SESSION_TOKEN"])
        return from_env if !@options[:profile] && from_env.set?
        web_identity = ENV["AWS_ROLE_ARN"] && ENV["AWS_WEB_IDENTITY_TOKEN_FILE"]
        unsupported("AWS_WEB_IDENTITY_TOKEN_FILE") if !@options[:profile] && web_identity
        if @settings["role_arn"] || @settings["sso_session"] || (@settings["sso_start_url"] && @settings["sso_account_id"])
          unsupported(@settings["role_arn"] ? "role_arn" : "SSO")
        end
        [@keys, @config].each do |source|
          static = Credentials.new(source["aws_access_key_id"], source["aws_secret_access_key"], source["aws_session_token"])
          return static if static.set?
        end
        provider = %w[credential_process sso_start_url credential_source web_identity_token_file login_session].find { |key| @settings[key] }
        unsupported(provider) if provider
        return from_env if from_env.set?
        unsupported("AWS_WEB_IDENTITY_TOKEN_FILE") if web_identity
        container = ENV["AWS_CONTAINER_CREDENTIALS_FULL_URI"] || ENV["AWS_CONTAINER_CREDENTIALS_RELATIVE_URI"]
        unsupported("container credentials") if container
        unsupported("instance metadata") unless ENV["AWS_EC2_METADATA_DISABLED"].to_s.downcase == "true"
        from_env
      end

      private

      def unsupported(name)
        raise Aws::Errors::UnsupportedConfigurationError, "unsupported AWS configuration: #{name}"
      end

      def sections(path)
        result = {}
        section = nil
        group = nil
        group_indent = 0
        File.foreach(path) do |raw|
          line = raw.strip
          next if line.empty? || line.start_with?("#", ";")
          header = line[/\A\[([^\]]+)\]/, 1]
          if header
            name = if header.match?(/\Aservices\s+/)
                     header.sub(/\Aservices\s+/, "services ")
                   else
                     "profile " + header.sub(/\Aprofile\s+/, "")
                   end
            section = (result[name] ||= {})
            group = nil
          elsif section
            key, value = line.split("=", 2)
            raise ArgumentError, "malformed AWS shared configuration in #{path}" unless value
            key, value = key.strip, value.strip
            indent = raw.size - raw.lstrip.size
            group = nil if group && indent <= group_indent
            section[group ? group + "." + key : key] = value
            if value.empty?
              group = key
              group_indent = indent
            end
          end
        end
        result
      rescue Errno::ENOENT
        {}
      end
    end
  end
end
