# frozen_string_literal: true

require "time"
require "rexml/document"

module Aws
  module PageableResponse
    class LastPageError < RuntimeError
      attr_reader :response

      def initialize(response)
        @response = response
        super("unable to fetch next page, end of results reached")
      end
    end
  end

  module Structure
    def key?(name)
      !self[name].nil?
    end

    def empty? = values.compact.empty?

    def to_h
      fields = {}
      each_pair do |key, value|
        fields[key] = Aws::Structure.unwrap(value) unless value.nil?
      end
      fields
    end
    alias to_hash to_h

    def self.unwrap(value)
      case value
      when Struct then value.to_h
      when Array then value.map { |entry| unwrap(entry) }
      when Hash then value.transform_values { |entry| unwrap(entry) }
      else value
      end
    end
  end

  module S3
    HttpResponse = Struct.new(:status_code, :headers, :body, :root)
    Context = Struct.new(:http_response, :params, :operation_name, :client)

    module Results
      def self.decode(op, wire, params)
        # The S3 plugin asks for URL encoding on version listings and decodes
        # only its own request. An explicit encoding belongs to the caller.
        decode_keys = op.output == :ListObjectVersionsOutput && !params[:encoding_type]
        values = {}
        Shapes::MEMBERS.fetch(op.output).each do |key, ref|
          value = case ref.location
                  when :headers
                    prefix = ref.wire.downcase
                    metadata = {}
                    wire.headers.each { |k, v| metadata[k.delete_prefix(prefix)] = v if k.start_with?(prefix) }
                    metadata
                  when :header
                    header_value(ref, wire.headers[ref.wire.downcase])
                  else
                    if key == op.output_payload
                      ref.type == :blob ? wire.body : structure(ref.shape, wire.root, decode_keys)
                    else
                      xml_member(ref, wire.root, decode_keys)
                    end
                  end
          values[key] = value
        end
        Types.build(op.output, values)
      end

      def self.header_value(ref, value)
        return nil unless value
        case ref.type
        when :timestamp then Time.parse(value).utc
        when :integer, :long then value.to_i
        when :boolean then value == "true"
        else value
        end
      rescue ArgumentError
        # S3 also exposes the unparsed Expires string.
        nil
      end

      def self.structure(shape, node, decode_keys)
        return nil unless node
        fields = {}
        Shapes::MEMBERS.fetch(shape).each do |key, ref|
          value = xml_member(ref, node, decode_keys)
          fields[key] = value
        end
        Types.build(shape, fields)
      end

      def self.xml_member(ref, root, decode_keys)
        if ref.type == :list
          item = Shapes::LISTS.fetch(ref.shape)
          wrapped = item.wire && root && root.elements[ref.wire]
          list = wrapped ? [] : Aws::Xml::DefaultList.new
          path = item.wire ? ref.wire + "/" + item.wire : ref.wire
          root.elements.each(path) { |node| list << xml_value(item, node, decode_keys) } if root
          list
        else
          node = root && root.elements[ref.wire]
          node && xml_value(ref, node, decode_keys)
        end
      end

      def self.xml_value(ref, node, decode_keys)
        return structure(ref.shape, node, decode_keys) if ref.type == :structure
        # The gem's REXML event adapter emits text events, skipping CDATA.
        text = node.texts.reject { |t| t.is_a?(REXML::CData) }.map(&:value).join
        case ref.type
        when :integer, :long then text.to_i
        when :boolean then text == "true"
        when :timestamp then Time.at(Time.parse(text).to_f).utc
        else
          if decode_keys && %i[key key_marker next_key_marker prefix delimiter].include?(ref.name)
            URI.decode_www_form_component(text.gsub(/%(?![0-9A-Fa-f]{2})/, "%25"))
          else
            text
          end
        end
      end
    end
  end
end

module Seahorse
  module Client
    class Response
      include Enumerable
      attr_reader :data, :context

      def initialize(data, context, model)
        @data = data
        @context = context
        @model = model
      end

      def [](name) = @data[name]
      def to_h = @data.to_h
      alias to_hash to_h
      def count(*args, &block) = @data.count(*args, &block)
      def key?(name) = @data.key?(name)
      def members = @data.members
      def empty? = @data.empty?
      def error = nil
      def successful? = @context.http_response.status_code.between?(200, 299)

      def respond_to?(name, private_methods = false)
        key = name.is_a?(String) ? name.to_sym : name
        return Aws::S3::Shapes::MEMBERS.fetch(@model.output).key?(key) if Aws::S3::Shapes::OUTPUT_FIELDS.include?(key)
        self.class.public_method_defined?(key) || (private_methods && (self.class.method_defined?(key) || self.class.private_method_defined?(key)))
      end

      def read_member(name)
        raise NoMethodError, "undefined response reader #{name}" unless Aws::S3::Shapes::MEMBERS.fetch(@model.output).key?(name)
        @data[name]
      end

      def next_page?
        return !!@data[@model.more] if @model.more
        tokens = next_tokens
        !tokens.empty? && tokens.any? { |key, value| @context.params[key] != value }
      end

      def last_page? = !next_page?

      def next_page(params = {})
        raise Aws::PageableResponse::LastPageError.new(self) if last_page?
        original = @context.params.reject { |k, _| @model.tokens.value?(k) }
        @context.client.call(@context.operation_name, original.merge(next_tokens).merge(params))
      end

      def each
        return enum_for(:each) unless block_given?
        page = self
        loop do
          yield page
          break if page.last_page?
          page = page.next_page
        end
      end
      alias each_page each

      private

      def next_tokens
        tokens = {}
        @model.tokens.each do |from, to|
          value = @data[from]
          tokens[to] = value unless value.nil? || value == ""
        end
        tokens
      end
    end
  end
end
