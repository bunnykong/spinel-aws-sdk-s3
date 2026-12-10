# frozen_string_literal: true

module Aws
  module S3
    class Presigner
      OPTIONS = %i[expires_in time virtual_host secure whitelist_headers response_target].freeze

      def initialize(options = {})
        options.each_key { |k| raise ArgumentError, "unsupported presigner option #{k.inspect}" unless k == :client }
        @client = options[:client] || Client.new
      end

      def presigned_url(operation, params = {})
        build(operation, params, false)[0]
      end

      def presigned_request(operation, params = {})
        build(operation, params, true)
      end

      private

      def build(operation, params, return_headers)
        settings = {}
        OPTIONS.each { |key| settings[key] = params.delete(key) }
        request = Request.new(operation, params, true)
        address = @client.request_address(request, settings[:virtual_host], settings[:secure] != false, operation.is_a?(Symbol))
        uri = URI.parse(address)
        pairs = request.pairs.dup
        returned = {}
        signed = {"host" => uri.authority}
        unsigned = Shapes::UNSIGNED_HEADERS - (settings[:whitelist_headers] || [])
        request.headers.each do |name, value|
          if name.start_with?("x-amz-")
            if return_headers
              returned[name] = value
            else
              pairs << [name, value]
              next
            end
          end
          signed[name] = value unless unsigned.include?(name)
        end
        qs = @client.signer.presign(request.model.verb, uri.path, pairs, signed, settings[:expires_in] || 900, settings[:time] || Time.now)
        [address + "?" + qs, returned]
      end
    end
  end
end
