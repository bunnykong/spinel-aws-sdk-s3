# frozen_string_literal: true

require "date"
require "base64"

module Aws
  module S3
    module Parameters
      def self.structure(shape, input, path = "params")
        if input.is_a?(Struct)
          expected = "Aws::S3::Types::#{shape}"
          raise ArgumentError, "expected #{path} to be a Hash or #{expected}" unless Types.accepts?(shape, input)
          typed = true
          fields = {}
          input.each_pair { |key, value| fields[key] = value }
          input = fields
        end
        raise ArgumentError, "expected #{path} to be a Hash" unless input.is_a?(Hash)
        members = Shapes::MEMBERS.fetch(shape)
        result = {}
        members.each_value do |ref|
          raise ArgumentError, "missing required parameter #{path}[:#{ref.name}]" if ref.required && input[ref.name].nil?
        end
        input.each do |key, value|
          next if value.nil?
          ref = members[key]
          raise ArgumentError, "unexpected parameter #{path}[#{key.inspect}]" unless ref
          if typed && ref.type == :list && Shapes::LISTS.fetch(ref.shape).type == :structure &&
             value.is_a?(Array) && value.any?(&:nil?)
            raise NoMethodError, "nil item in #{path}[#{key.inspect}]"
          end
          result[key] = convert(ref, value, "#{path}[#{key.inspect}]")
        end
        result
      end

      def self.convert(ref, value, path)
        case ref.type
        when :string
          return value.to_s if value.is_a?(String) || value.is_a?(Symbol)
        when :blob
          return value if value.is_a?(String) || (value.respond_to?(:read) && value.respond_to?(:rewind) && (ref.name == :body || value.respond_to?(:size)))
        when :integer, :long
          begin
            return Integer(value) if value.is_a?(Integer) || value.is_a?(Float) || value.is_a?(String)
          rescue ArgumentError, RangeError
            raise ArgumentError, "expected #{path} to be an integer"
          end
        when :boolean
          return true if value == true || value == "true"
          return false if value == false || value == "false"
        when :timestamp
          return value if value.is_a?(Time)
          return value.to_time if value.is_a?(Date)
          return Time.at(value) if value.is_a?(Numeric)
          begin
            return Time.parse(value) if value.is_a?(String)
          rescue ArgumentError
            raise ArgumentError, "expected #{path} to be a timestamp"
          end
        when :structure then return structure(ref.shape, value, path)
        when :list
          if value.is_a?(Enumerable)
            item = Shapes::LISTS.fetch(ref.shape)
            items = []
            value.to_a.each_with_index { |v, i| items << convert(item, v, "#{path}[#{i}]") }
            return items
          end
        when :map
          value = value.to_h if value.is_a?(Struct)
          if value.is_a?(Hash)
            key_ref, val_ref = Shapes::MAPS.fetch(ref.shape)
            result = {}
            value.each { |k, v| result[convert(key_ref, k, path)] = convert(val_ref, v, "#{path}[#{k.inspect}]") }
            return result
          end
        end
        raise ArgumentError, "expected #{path} to be #{ref.type}"
      end
    end

    class Request
      attr_reader :model, :params, :pairs, :headers, :body, :endpoint_options
      NAMESPACE = "http://s3.amazonaws.com/doc/2006-03-01/"

      def initialize(operation, input, presign = false, config = nil)
        operation = operation.to_sym if operation.is_a?(String)
        @model = Shapes::OPERATIONS.fetch(operation) { raise ArgumentError, "unsupported S3 operation #{operation.inspect}" }
        @endpoint_options = {}
        if input.is_a?(Hash)
          @endpoint_options = input.select { |k, _| %i[use_accelerate_endpoint use_dualstack_endpoint].include?(k) }
          input = input.reject { |k, _| @endpoint_options.key?(k) } unless @endpoint_options.empty?
        end
        @params = Parameters.structure(@model.input, input)
        if config && !presign
          if @model.download_checksum && config.response_checksum_validation == "when_supported"
            @params[@model.download_checksum] ||= "ENABLED"
            input[@model.download_checksum] = @params[@model.download_checksum] if input.is_a?(Struct)
          end
          automatic = config.request_checksum_calculation == "when_supported" || Shapes::REQUIRED_CHECKSUM.include?(operation)
          if automatic && @model.upload_checksum && !@params.keys.any? { |key| checksum_header?(key) }
            @params[@model.upload_checksum] ||= "CRC32"
            input[@model.upload_checksum] = @params[@model.upload_checksum] if input.is_a?(Struct)
          end
        end
        @pairs = []
        @headers = {}
        @body = ""
        fixed_query = @model.uri.split("?", 2)[1]
        @pairs << fixed_query.split("=", 2) if fixed_query
        members = Shapes::MEMBERS.fetch(@model.input)
        members.each_value do |ref|
          value = @params[ref.name]
          value ||= "url" if ref.name == :encoding_type && operation == :list_object_versions
          next if value.nil?
          case ref.location
          when :querystring then @pairs << [ref.wire, scalar(ref, value)]
          when :header then @headers[ref.wire.downcase] = scalar(ref, value)
          when :headers
            value.each { |key, v| @headers[ref.wire.downcase + key.downcase] = v }
          when :body
            if ref.type == :blob
              @body = value
            else
              @body = "<#{ref.wire} xmlns=\"#{NAMESPACE}\">" + xml_fields(ref.shape, value) + "</#{ref.wire}>"
            end
          end
        end
        customer_keys
        return if presign
        if @model.input_payload
          @headers["content-type"] ||= @model.input_payload == :body ? "application/octet-stream" : "application/xml"
        end
      end

      private

      def checksum_header?(key)
        Shapes::MEMBERS.fetch(@model.input).fetch(key).wire.downcase.start_with?("x-amz-checksum-")
      end

      def customer_keys
        %w[x-amz-server-side-encryption-customer-key x-amz-copy-source-server-side-encryption-customer-key].each do |name|
          if (raw = @headers[name])
            @headers[name] = Base64.strict_encode64(raw)
            @headers[name + "-md5"] = Base64.strict_encode64(OpenSSL::Digest::MD5.digest(raw))
          end
        end
      end

      def scalar(ref, value)
        case ref.type
        when :timestamp then ref.format == "iso8601" ? value.getutc.iso8601 : value.httpdate
        when :list then value.join(", ")
        else value.to_s
        end
      end

      def xml_fields(shape, values)
        fields = +""
        Shapes::MEMBERS.fetch(shape).each_value do |ref|
          value = values[ref.name]
          fields << xml_element(ref.wire, ref, value) unless value.nil?
        end
        fields
      end

      def xml_element(name, ref, value)
        case ref.type
        when :list
          item = Shapes::LISTS.fetch(ref.shape)
          inner = value.map { |v| xml_element(item.wire || name, item, v) }.join
          item.wire ? "<#{name}>#{inner}</#{name}>" : inner
        when :structure
          "<#{name}>" + xml_fields(ref.shape, value) + "</#{name}>"
        else
          text = scalar(ref, value).gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;")
          "<#{name}>" + text.gsub("\r", "&#xD;").gsub("\n", "&#xA;") + "</#{name}>"
        end
      end
    end
  end
end
