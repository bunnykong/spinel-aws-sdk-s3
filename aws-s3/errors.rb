# frozen_string_literal: true

require "rexml/document"

module Seahorse
  module Client
    class NetworkingError < StandardError
      attr_reader :original_error

      def initialize(error, message = nil)
        @original_error = error
        super(message || error.message)
      end
    end
  end
end

module Aws
  module S3
    module Errors
      class ServiceError < StandardError
        attr_reader :code, :context

        def initialize(code, message, context = nil)
          @code = code
          @context = context
          super(message)
        end
      end
      class NotFound < ServiceError; end
      class PreconditionFailed < ServiceError; end
      class Forbidden < ServiceError; end
      class NoSuchKey < ServiceError; end
      class NoSuchVersion < ServiceError; end
      class InvalidRange < ServiceError; end
      class NoSuchUpload < ServiceError; end
      class AccessDenied < ServiceError; end
      class NoSuchBucket < ServiceError; end
      class InvalidRequest < ServiceError; end
      class InvalidArgument < ServiceError; end
      class BadDigest < ServiceError; end
      class InvalidPart < ServiceError; end
      class InvalidPartOrder < ServiceError; end
      class EntityTooSmall < ServiceError; end
      class SlowDown < ServiceError; end
      class InternalError < ServiceError; end
      class ServiceUnavailable < ServiceError; end
      class Throttling < ServiceError; end
      class RequestTimeout < ServiceError; end
      class ConditionalRequestConflict < ServiceError; end

      def self.from_response(status, root, context)
        # temporary: Spinel gap 2 (SPINEL-GAPS.md)
        code = root && root.elements["Code"]&.text
        message = root && root.elements["Message"]&.text
        code ||= case status
                 when 403 then "Forbidden"
                 when 404 then "NotFound"
                 when 412 then "PreconditionFailed"
                 when 416 then "InvalidRange"
                 when 429 then "Throttling"
                 when 500 then "InternalError"
                 when 503 then "ServiceUnavailable"
                 else "Http#{status}Error"
                 end
        case code
        when "NotFound" then NotFound.new(code, message, context)
        when "PreconditionFailed" then PreconditionFailed.new(code, message, context)
        when "Forbidden" then Forbidden.new(code, message, context)
        when "NoSuchKey" then NoSuchKey.new(code, message, context)
        when "NoSuchVersion" then NoSuchVersion.new(code, message, context)
        when "InvalidRange" then InvalidRange.new(code, message, context)
        when "NoSuchUpload" then NoSuchUpload.new(code, message, context)
        when "AccessDenied" then AccessDenied.new(code, message, context)
        when "NoSuchBucket" then NoSuchBucket.new(code, message, context)
        when "InvalidRequest" then InvalidRequest.new(code, message, context)
        when "InvalidArgument" then InvalidArgument.new(code, message, context)
        when "BadDigest" then BadDigest.new(code, message, context)
        when "InvalidPart" then InvalidPart.new(code, message, context)
        when "InvalidPartOrder" then InvalidPartOrder.new(code, message, context)
        when "EntityTooSmall" then EntityTooSmall.new(code, message, context)
        when "SlowDown" then SlowDown.new(code, message, context)
        when "InternalError" then InternalError.new(code, message, context)
        when "ServiceUnavailable" then ServiceUnavailable.new(code, message, context)
        when "Throttling" then Throttling.new(code, message, context)
        when "RequestTimeout" then RequestTimeout.new(code, message, context)
        when "ConditionalRequestConflict" then ConditionalRequestConflict.new(code, message, context)
        else ServiceError.new(code, message, context)
        end
      end
    end
  end
end
