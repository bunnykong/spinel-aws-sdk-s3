# frozen_string_literal: true

module Seahorse
  module Client
    module NetHttp
      class Handler
        class TruncatedBodyError < IOError; end
      end
    end

    class NetworkingError < StandardError
      attr_reader :original_error

      def initialize(error)
        @original_error = error
        super(error.message)
      end
    end
  end
end

module Aws
  module Errors
    class MissingRegionError < ArgumentError; end
    class ChecksumError < RuntimeError; end
    class MissingCredentialsError < RuntimeError; end

    class ServiceError < RuntimeError
      def self.code
        short_name = name.split("::").last
        short_name unless short_name == "ServiceError"
      end

      def initialize(context, message, code: nil)
        @s3_request_context = context
        @s3_error_code = code || self.class.code
        super(message.to_s.empty? ? self.class.name : message)
      end

      def code = @s3_error_code
      def context = @s3_request_context
      def retryable? = false
      def throttling? = false
    end
  end

  module Sigv4
    module Errors
      class MissingCredentialsError < ArgumentError; end
    end
  end

  module Xml
    class DefaultList < Array
      def nil? = empty?
    end
    class Parser
      class ParsingError < RuntimeError; end
    end
  end

  module S3
    module Errors
      class ServiceError < Aws::Errors::ServiceError; end

      class InvalidObjectState < ServiceError
        attr_reader :data

        def initialize(context, message, code: nil)
          super(context, message, code: code)
          node = Errors.error_node(context&.http_response&.root)
          @data = Results.structure(:InvalidObjectState, node, false) || Types::InvalidObjectState.new
        end

        def storage_class = @data.storage_class
        def access_tier = @data.access_tier
      end

      def self.error_node(root)
        root && root.name == "ErrorResponse" ? root.elements["Error"] : root
      end

      def self.from_response(wire, context)
        # temporary: Spinel gap 2 (SPINEL-GAPS.md)
        root = error_node(wire.root)
        code = root && root.elements["Code"]&.text
        message = root && root.elements["Message"]&.text
        status = wire.status_code
        code ||= Shapes::BODYLESS_ERRORS.fetch(status) { "Http#{status}Error" }
        build(code, message || "", context)
      end
    end
  end
end
