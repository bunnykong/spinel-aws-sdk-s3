# frozen_string_literal: true

require "stringio"
require "pathname"
require_relative "checksums"

module Seahorse
  module Client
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
        @size += bytes.bytesize
        bytes.bytesize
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
      attr_reader :received, :callback_failure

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
        @output = nil
        @digest = nil
        @expected = nil
        @finished = false
      end

      def callback? = !@callback.nil?
      def delivered_range_block? = @explicit_range && callback? && @received > 0

      def resumable?
        @download && !@explicit_range && (@path || @callback) && @received > 0
      end

      def read(res, resume_at)
        status = res.code.to_i
        fields = {}
        res.each_header { |k, v| fields[k] = v }
        success = status.between?(200, 299)
        stream = success && @download
        if stream && resume_at
          start = fields["content-range"].to_s[/\Abytes (\d+)-/, 1]
          unless status == 206 && start && start.to_i == resume_at
            raise ArgumentError, "unsupported resumed GET response at byte #{resume_at}: expected matching Content-Range"
          end
        end
        output = stream ? open_target(fields, resume_at) : StringIO.new("".b)
        wire = HttpResponse.new(status, fields, output, nil)
        @context.http_response = wire
        unless @model.verb == "HEAD" || [204, 304].include?(status)
          read_bytes(res, output, fields, stream)
        end
        wire
      end

      def finish(wire)
        success = wire.status_code.between?(200, 299)
        output = wire.body
        if success && @download
          if @digest && @digest.encoded != @expected
            raise Aws::Errors::ChecksumError, "checksum mismatch: expected #{@expected}, computed #{@digest.encoded}"
          end
          output.rewind if output.respond_to?(:rewind)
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
          if @output
            @target.rewind
            @target.truncate(0) if @target.respond_to?(:truncate)
          end
          @output = @target
        else
          @output = StringIO.new("".b)
        end
        @received = 0
        if @validate
          @digest = nil
          Checksum::PRIORITY.each do |name|
            sum = headers["x-amz-checksum-" + name.downcase]
            next unless sum && !sum.match?(/-\d+\z/)
            @expected = sum
            @digest = Checksum.new(name)
            break
          end
        end
        @output
      end

      def read_bytes(res, output, fields, stream)
        count = 0
        begin
          res.read_body do |chunk|
            next if chunk.empty?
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

      def interpret(wire, success)
        raw = wire.body.string.lstrip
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
