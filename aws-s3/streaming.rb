# frozen_string_literal: true

require "stringio"
require "pathname"
require_relative "checksums"

module Seahorse
  module Client
    module Http
      class Headers
        def initialize = @fields = {}
        def [](name) = @fields[name.to_s.downcase]
        def []=(name, value)
          @fields[name.to_s.downcase] = value.to_s
        end
        def key?(name) = @fields.key?(name.to_s.downcase)
        alias include? key?
        alias has_key? key?
        def each
          unless block_given?
            # Temporary: Spinel snapshots Hash#enum_for(:each) (SPINEL-GAPS.md, 11).
            fields = @fields
            return Enumerator.new { |y| fields.each { |key, value| y << [key, value] } }
          end
          @fields.each { |key, value| yield key, value }
          nil
        end
        alias each_pair each
        def keys = @fields.keys
        def values = @fields.values
        def values_at(*names) = names.map { |n| self[n] }
        def delete(name) = @fields.delete(name.to_s.downcase)
        def clear = @fields = {}
        def to_h = @fields.dup
        alias to_hash to_h
        def update(other)
          other.each_pair { |k, v| self[k] = v }
          self
        end
      end
    end

    # Spinel does not support inheriting from File. Own the same handle for
    # the lifetime of the request, including all range retries.
    class ManagedFile
      def initialize(path, mode)
        @io = File.open(path, mode)
      end
      def write(bytes) = @io.write(bytes)
      def read(*args) = @io.read(*args)
      def size = @io.size
      def rewind = @io.rewind
      def close = @io.close
      def closed? = @io.closed?
      def path = @io.path
      def open? = !@io.closed?
    end

    class BlockIO
      attr_reader :size
      def initialize(callback, headers)
        @callback = callback
        @headers = headers
        @size = 0
      end

      def write(bytes)
        @callback.call(bytes, @headers)
      ensure
        @size += bytes.bytesize
      end

      def read(count = nil, buffer = nil)
        value = count ? nil : ""
        buffer ? buffer.replace(value || "") : value
      end
    end
  end
end

module Aws
  module S3
    module Plugins
      class NonRetryableStreamingError < StandardError
        attr_reader :original_error
        def initialize(error)
          @original_error = error
          super("cannot replay a streaming callback: #{error.message}")
        end
      end

      class RetryableBlockIO < Seahorse::Client::BlockIO
        def rewind; end
        def truncate(_length); end
      end

      class RetryableManagedFile
        def initialize(file)
          @file = file
        end
        def write(bytes) = @file.write(bytes)
        def read(*args) = @file.read(*args)
        def size = @file.size
        def open? = !@file.closed?
        def close = @file.close
        def rewind; end
        def truncate(_length); end
      end
    end

    class ResponseReader
      class InvalidResume < IOError; end
      attr_reader :received, :callback_failure, :etag

      def initialize(request, target, callback, context)
        @context = context
        @model = request.model
        @download = @model.output_payload == :body
        @explicit_range = request.headers.key?("range")
        @path = target.to_s if target.is_a?(String) || target.is_a?(Pathname)
        @callback = target.is_a?(Proc) ? target : (target ? nil : callback)
        @target = target unless @path || @callback
        if @target && !(@target.respond_to?(:write) && @target.respond_to?(:rewind))
          raise ArgumentError, "unsupported response_target: expected a path, callback or writable, rewindable IO"
        end
        @validate = @download && request.params[:checksum_mode] == "ENABLED"
        @received = 0
        @total = 0
        @output = nil
        @digest = nil
        @expected = nil
        @finished = false
      end

      def callback? = !@callback.nil?
      def remaining? = @received < @total
      def delivered_range_block? = @explicit_range && callback? && @received > 0

      def resumable?
        @download && !@explicit_range && (@path || @callback) && @received > 0
      end

      def cannot_reset?
        @output && @target && !@target.respond_to?(:truncate)
      end

      def reset_target
        @target.truncate(0) if @output && @target
      end

      def read(res, resume_at)
        status = res.code.to_i
        fields = Seahorse::Client::Http::Headers.new
        res.each_header { |k, v| fields[k] = v }
        success = status.between?(200, 299)
        stream = success && @download
        if stream
          if resume_at
            validate_resume(status, fields, resume_at)
          else
            @etag = fields["etag"]
            @total = fields["content-length"].to_i
          end
        end
        output = stream ? open_target(fields, resume_at) : StringIO.new("".b)
        wire = HttpResponse.new(status, fields, output, nil)
        @context.http_response = wire
        unless @model.verb == "HEAD" || [204, 304].include?(status)
          read_bytes(res, output, fields, stream, resume_at)
          if stream && resume_at && @received != @total
            raise Seahorse::Client::NetHttp::Handler::TruncatedBodyError, "incomplete resumed GET body"
          end
        end
        wire
      ensure
        @target.rewind if @output && @target
      end

      def finish(wire)
        success = wire.status_code.between?(200, 299)
        output = wire.body
        if success && @download
          if @digest && @digest.encoded != @expected
            raise Aws::Errors::ChecksumError, "checksum mismatch: expected #{@expected}, computed #{@digest.encoded}"
          end
          @context.checksum_validated = @digest.name if @digest
          output.rewind if !output.equal?(@target) && output.respond_to?(:rewind)
          close_file
        else
          output.rewind
          interpret(wire, success)
        end
        @finished = true
        wire
      end

      def close
        close_file
        if !@finished && @opened && @explicit_range && @path && File.exist?(@path)
          File.unlink(@path)
        end
      end

      private

      def validate_resume(status, headers, offset)
        expected = "bytes #{offset}-#{@total - 1}/#{@total}"
        size = headers["content-length"]
        unless status == 206 && headers["content-range"] == expected &&
               (!size || size == (@total - offset).to_s) && headers["etag"] == @etag
          raise InvalidResume, "resumed GET requires the original ETag and Content-Range #{expected}"
        end
      end

      def close_file
        @file.close if @file && !@file.closed?
      end

      def open_target(headers, resume_at)
        return @output if resume_at
        if @path
          close_file
          @file = Seahorse::Client::ManagedFile.new(@path, "w+b")
          @opened = true
          @output = @explicit_range ? @file : Plugins::RetryableManagedFile.new(@file)
        elsif @callback
          @output = if @explicit_range
                      Seahorse::Client::BlockIO.new(@callback, headers)
                    else
                      Plugins::RetryableBlockIO.new(@callback, headers)
                    end
        elsif @target
          @output = @target
        else
          @output = StringIO.new("".b)
        end
        @received = 0
        if @validate
          @digest = nil
          Checksum::PRIORITY.each do |name|
            sum = headers["x-amz-checksum-" + name.downcase]
            next unless sum
            break if sum.match?(/-\d+\z/)
            @expected = sum
            @digest = Checksum.new(name)
            break
          end
        end
        @output
      end

      def read_bytes(res, output, fields, stream, resume_at)
        count = 0
        begin
          each_body_chunk(res, stream && resume_at && !fields["content-length"]) do |chunk|
            next if chunk.empty?
            raise InvalidResume, "resumed GET exceeded original length" if resume_at && stream && @received + chunk.bytesize > @total
            if stream && @callback
              begin
                output.write(chunk)
              rescue StandardError => error
                cause = if error.is_a?(IOError) || error.is_a?(SystemCallError) || error.is_a?(Timeout::Error)
                          Seahorse::Client::NetworkingError.new(error)
                        else
                          error
                        end
                @callback_failure = @explicit_range ? cause : Plugins::NonRetryableStreamingError.new(cause)
                raise @callback_failure
              end
            else
              output.write(chunk)
              @target.write(chunk) if !stream && @output && @target
            end
            count += chunk.bytesize
            if stream
              @received += chunk.bytesize
              @digest.update(chunk) if @digest
            end
          end
        rescue EOFError
          raise unless fields["content-length"] && count != fields["content-length"].to_i
        end
        # temporary: Spinel gap 4 (SPINEL-GAPS.md)
        if fields["content-length"] && count != fields["content-length"].to_i
          raise Seahorse::Client::NetHttp::Handler::TruncatedBodyError, "received #{count} of #{fields['content-length']} bytes"
        end
      end

      # A lengthless 206 can only be checked at its framing boundary. Keep
      # the provisional suffix on disk until it is safe to call the consumer.
      def each_body_chunk(res, provisional)
        unless provisional
          res.read_body { |chunk| yield chunk }
          return
        end
        remaining = @total - @received
        Tempfile.create("s3-range", binmode: true) do |suffix|
          res.read_body do |chunk|
            remaining -= chunk.bytesize
            raise InvalidResume, "resumed GET exceeded original length" if remaining < 0
            suffix.write(chunk)
          end
          raise InvalidResume, "incomplete resumed GET body" unless remaining.zero?
          suffix.rewind
          while (part = suffix.read(64 * 1024))
            yield part
          end
        end
      end

      def interpret(wire, success)
        raw = wire.body.string.lstrip
        wire.body = @target if @output && @target
        needs_xml = Shapes::MEMBERS.fetch(@model.output).any? { |_, ref| ref.location == :body && ref.type != :blob }
        if wire.status_code == 200 && needs_xml && !raw.match?(/<[A-Za-z0-9_]/)
          wire.status_code = 500
          error = Errors.build("InternalError", "Empty or incomplete response body", @context)
          raise Seahorse::Client::NetworkingError.new(error)
        end
        unless raw.empty?
          begin
            wire.root = REXML::Document.new(raw).root
          rescue REXML::ParseException => error
            raise Aws::Xml::Parser::ParsingError, error.message if success
          end
        end
        raise Errors.from_response(wire, @context) unless success
        if wire.status_code == 200 && wire.root && wire.root.name == "Error"
          wire.status_code = 500
          raise Errors.from_response(wire, @context)
        end
      end
    end
  end
end
