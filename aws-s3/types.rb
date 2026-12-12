# frozen_string_literal: true

require "time"
require "json"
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
    def self.member_index(keys, name)
      if name.is_a?(Integer)
        raise IndexError, "offset #{name} outside of struct" unless name.between?(-keys.length, keys.length - 1)
        return keys[name]
      end
      raise TypeError, "expected a member name or index" unless name.is_a?(String) || name.is_a?(Symbol)
      key = name.to_sym
      raise NameError, "no member '#{key}' in struct" unless keys.include?(key)
      key
    end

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

    def to_json(*args)
      Aws::Structure.display(self).inspect.to_json(*args)
    end

    def self.display(value)
      case value
      when Struct
        redacted = Aws::S3::Shapes::SENSITIVE.fetch(value.class.name.split("::").last, [])
        fields = {}
        value.each_pair { |key, entry| fields[key] = redacted.include?(key) ? "[FILTERED]" : display(entry) }
        fields
      when Array then value.map { |entry| display(entry) }
      when Hash then value.transform_values { |entry| display(entry) }
      else value
      end
    end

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
    Context = Struct.new(:http_response, :params, :operation_name, :client, :retries, :checksum_validated)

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
        when :timestamp
          value.match?(/\A-?\d+(?:\.\d+)?\z/) ? Time.at(value.to_f).getlocal(0) : Time.parse(value).getlocal(0)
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
          node = nil
          root.elements.each(ref.wire) { |element| node = element } if root
          node && xml_value(ref, node, decode_keys)
        end
      end

      def self.xml_value(ref, node, decode_keys)
        return structure(ref.shape, node, decode_keys) if ref.type == :structure
        # The gem's REXML event adapter emits text events, skipping CDATA.
        text = node.texts.reject { |t| t.is_a?(REXML::CData) }.map(&:value).join
        return nil if text.empty? && ref.type != :string
        case ref.type
        when :integer, :long then text.to_i
        when :boolean then text == "true"
        when :timestamp then xml_time(text)
        else
          if decode_keys && %i[key key_marker next_key_marker prefix delimiter].include?(ref.name)
            URI.decode_www_form_component(text.gsub(/%(?![0-9A-Fa-f]{2})/, "%25"))
          else
            text
          end
        end
      end

      # S3 returns a UTC timestamp for every listed object. Avoid the general
      # date parser for that form, but keep the SDK's Float round trip.
      def self.xml_time(text)
        seconds = case text
                  when /\A\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?Z\z/ then Time.iso8601(text).to_f
                  when /^[\d.]+$/ then text.to_f
                  else Time.parse(text).to_f
                  end
        Time.at(seconds).utc
      rescue ArgumentError
        raise "unhandled timestamp format `#{text}'"
      end
    end
  end
end

module Seahorse
  module Client
    class Response
      attr_reader :data, :context

      def initialize(data, context, model)
        @data = data
        @context = context
        @model = model
      end

      def [](name) = @data[Aws::Structure.member_index(members, name)]
      def []=(name, value)
        @data[Aws::Structure.member_index(members, name)] = value
      end

      def dup = Response.build(@data.dup, @context, @model)

      def clone(freeze: nil)
        copied_data = @data.dup
        copied_data.freeze if freeze || (freeze.nil? && @data.frozen?)
        response = Response.build(copied_data, @context, @model)
        response.instance_variable_set(:@has_next, @has_next)
        response.freeze if freeze || (freeze.nil? && frozen?)
        response
      end
      def values_at(*indexes) = @data.values_at(*indexes)
      def to_h = @data.to_h
      def to_json(*args)
        to_h.to_json(*args)
      end
      alias to_hash to_h
      def count(*args, &ignored)
        raise ArgumentError, "count expects no arguments" unless args.empty?
        members.length
      end
      def size = members.length
      def key?(name) = !self[name].nil?
      def members = @data.members
      def empty? = @data.empty?
      def error = nil
      def checksum_validated = @context.checksum_validated
      def on_success
        yield self if successful?
        self
      end
      def successful? = @context.http_response.status_code.between?(200, 299)

      def next_page?
        return @has_next unless @has_next.nil?
        @has_next = if @model.more
                      !!@data[@model.more]
                    else
                      next_tokens.any? { |key, value| @context.params[key] != value }
                    end
      end

      def last_page? = !next_page?

      def next_page(params = {})
        raise Aws::PageableResponse::LastPageError.new(self) if last_page?
        original = @context.params.to_h.reject { |k, _| @model.tokens.value?(k) }
        @context.client.call(@context.operation_name, original.merge(next_tokens).merge(params))
      end

      def each(&block)
        return enum_for(:each_page) unless block
        # A native Enumerable shortcut can bypass the response method and start
        # fetching pages. Refuse that implicit walk before yielding (gap 9).
        if RUBY_ENGINE == "spinel"
          source = block.source_location
          if source && source[0].end_with?("/builtins/enumerable.rb")
            raise NoMethodError, "implicit page enumeration is unsupported; use members.size or each_page"
          end
        end
        each_page(&block)
      end

      def each_page
        return enum_for(:each_page) unless block_given?
        page = self
        loop do
          yield page
          break if page.last_page?
          page = page.next_page
        end
      end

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
