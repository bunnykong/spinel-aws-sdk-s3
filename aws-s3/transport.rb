# frozen_string_literal: true

require "net/http"
require "openssl"
require "stringio"
require "tempfile"
require "base64"
require_relative "streaming"
require_relative "retries"
require_relative "connection_pool"

module Aws
  module S3
    # A signed upload must be repeatable. Keep regular files on disk and spool
    # other streams once so their first byte can be sent again after a retry.
    class Payload
      attr_reader :size, :sha256
      CHUNK = 64 * 1024

      def initialize(body, calculate_checksum)
        @owned = nil
        @reopened = nil
        if (body.is_a?(File) || body.is_a?(Tempfile)) && body.closed?
          @reopened = File.open(body.path, "rb")
          body = @reopened
        end
        body = StringIO.new(body) if body.is_a?(String)
        @size = body.size if body.respond_to?(:size) && (!body.is_a?(File) || body.stat.file?)
        unless @size.is_a?(Integer) && @size >= 0
          raise ArgumentError, "upload body must report its total byte size"
        end
        if !calculate_checksum && body.respond_to?(:pos) && body.pos != 0
          raise ArgumentError, "rewind a positioned upload body or request an automatic checksum"
        end
        if body.is_a?(File) || body.is_a?(StringIO) || body.is_a?(Tempfile)
          @io = body
        else
          body.rewind if calculate_checksum
          @owned = Tempfile.create("s3-upload", binmode: true)
          while (part = body.read(CHUNK)) && !part.empty?
            @owned.write(part)
          end
          raise ArgumentError, "upload bytes must match size; rewind the body" unless @owned.size == @size
          @io = @owned
          @source = body
        end
        digest = OpenSSL::Digest.new("SHA256")
        each_chunk { |chunk| digest.update(chunk) }
        @sha256 = digest.hexdigest
      rescue StandardError
        close
        raise
      end

      def checksum(algorithm)
        unless %w[CRC32 SHA1 SHA256].include?(algorithm)
          if %w[CRC32C CRC64NVME].include?(algorithm)
            raise ArgumentError, "CRC32C and CRC64NVME requires CRT support - install the aws-crt gem"
          end
          raise ArgumentError, "#{algorithm} is not a supported checksum algorithm."
        end
        return Base64.strict_encode64([@sha256].pack("H*")) if algorithm == "SHA256"
        digest = Checksum.new(algorithm)
        each_chunk { |chunk| digest.update(chunk) }
        digest.encoded
      end

      def each_chunk
        @io.rewind
        while (part = @io.read(CHUNK)) && !part.empty?
          yield part
        end
      ensure
        @io.rewind
      end

      def attach(req, expect_continue)
        req["content-length"] = @size.to_s
        @io.rewind
        @offset = 0
        req["expect"] = "100-continue" if expect_continue && @size > 0
        req.body_stream = self
      end

      # Track bytes consumed even when the peer returns no response headers.
      # temporary: Spinel gaps 6 and 7 (SPINEL-GAPS.md)
      def readpartial(length, buffer = nil)
        part = @io.read(length)
        raise EOFError if !part || part.empty?
        @offset += part.bytesize
        @io.seek(@offset, IO::SEEK_SET) if @io.is_a?(File)
        buffer ? buffer.replace(part) : part
      end

      def close
        @reopened.close if @reopened
        if @owned
          @owned.close
          File.unlink(@owned.path)
          # Spooling consumed the adapter even if the peer declined the body before its first byte.
          @source.rewind if @source && @offset == 0
        end
      end
    end

    # CRuby handles Expect in Net::HTTP itself. Spinel exposes the body-stream
    # writer separately and skips informational replies in its response reader.
    class UploadConnection < Net::HTTP
      attr_accessor :last_used

      def configure_proxy(proxy)
        user = URI.decode_www_form_component(proxy.user) if proxy.user
        password = URI.decode_www_form_component(proxy.password) if proxy.password
        if respond_to?(:proxy_address=)
          self.proxy_address = proxy.hostname
          self.proxy_port = proxy.port
          self.proxy_user = user
          self.proxy_pass = password
        else
          @forward_proxy = proxy
          @proxy_auth = "Basic " + Base64.strict_encode64("#{user}:#{password}") if user
        end
      end

      def prepare(req, timeout)
        @wait_for_upload = req["expect"] ? timeout : nil
        if @forward_proxy && !use_ssl?
          req.path.prepend("http://" + req["host"])
          req["proxy-authorization"] = @proxy_auth if @proxy_auth
        end
      end

      private

      def end_transport(req, res)
        super
        @last_used = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end

      def connect
        super
      rescue OpenSSL::SSL::SSLError, Net::OpenTimeout
        # Temporary for Spinel (SPINEL-GAPS.md, 14). Its failed handshake
        # leaves a shutdown error for the next socket on this thread. The
        # bounds check drains that queue on a separate, unused context.
        if use_ssl? && OpenSSL::SSL::SSLContext.respond_to?(:check_proto)
          OpenSSL::SSL::SSLContext.new.min_version = nil
        end
        raise
      end

      # Temporary for Spinel's missing proxy arguments (SPINEL-GAPS.md, 13).
      # Use Net::HTTP's timed I/O and response parser before its TLS handshake.
      def connect_with_timeout
        return super unless @forward_proxy
        @socket = TCPSocket.new(@forward_proxy.hostname, @forward_proxy.port, connect_timeout: @open_timeout)
        if use_ssl?
          target = "#{address}:#{port}"
          headers = "CONNECT #{target} HTTP/1.1\r\nHost: #{target}\r\n"
          headers << "Proxy-Authorization: #{@proxy_auth}\r\n" if @proxy_auth
          wire_write(headers + "\r\n")
          read_response("HEAD", false).value
        end
        @socket
      rescue IO::TimeoutError
        raise Net::OpenTimeout
      end

      def write_body_stream(io, chunked, length)
        if @wait_for_upload && length > 0 && IO.select([@socket], nil, nil, @wait_for_upload)
          @wire_socket = @socket
          loop do
            status = wire_gets
            raise EOFError, "end of file reached" unless status
            code = status[%r{\AHTTP/\S+ (\d{3})(?:\s|$)}, 1].to_i
            unless code.between?(100, 199) && code != 101
              @wire_buffer = status + @wire_buffer
              return
            end
            while (line = wire_gets) && !line.strip.empty?
            end
            break if code == 100 || (@wire_buffer.empty? && !IO.select([@socket], nil, nil, @wait_for_upload))
          end
        end
        super
      end
    end

    # Bind the endpoint to one attempt. The client may be shared by threads
    # following different redirects. Only the idle connections are shared.
    class PooledConnection
      def initialize(config, uri)
        @config = config
        @uri = uri
      end

      def request(req)
        ConnectionPool.for(@config).session_for(@uri) do |http|
          http.prepare(req, @config.http_continue_timeout)
          http.request(req) { |res| yield res }
        end
      end
    end

    class Transport
      def initialize(signer, config)
        @signer = signer
        @config = config
        @policy = RetryPolicy.new(config)
      end

      def connection(uri)
        PooledConnection.new(@config, uri)
      end

      def request(request, address, context, target = nil, &consumer)
        uri = URI.parse(address)
        headers = request.headers.dup
        algorithm = headers["x-amz-sdk-checksum-algorithm"]
        calculate_checksum = algorithm && !headers.keys.any? { |k| k.start_with?("x-amz-checksum-") }
        payload = Payload.new(request.body, calculate_checksum)
        if headers["content-length"] && headers["content-length"].to_i != payload.size
          raise ArgumentError, "content_length must equal the upload body size"
        end
        if calculate_checksum
          headers["x-amz-sdk-checksum-algorithm"] = algorithm.upcase
          checksum_header = "x-amz-checksum-" + algorithm.downcase
          headers[checksum_header] ||= payload.checksum(algorithm.upcase)
        end
        attempts = @config.retry_mode == "legacy" ? @config.retry_limit + 1 : @config.max_attempts
        attempt = 1
        redirected = false
        pairs = request.pairs
        reader = ResponseReader.new(request, target, consumer, context)
        resume_at = nil
        cost = 1
        loop do
          throttled = false
          retry_after = nil
          begin
            context.retries = attempt - 1
            @policy.before_send
            req = build_request(request.model.verb, uri, pairs, headers, payload)
            wire = nil
            connection(uri).request(req) do |res|
              wire = reader.read(res, resume_at)
            end
            reader.finish(wire)
            @policy.success(cost)
            return wire
          rescue Errors::ServiceError => error
            response = context.http_response
            if resume_at && response.status_code == 412 && request.headers["if-match"] != reader.etag
              raise Seahorse::Client::NetworkingError.new(error)
            end
            if response.status_code == 307 && @config.follow_redirects && !redirected
              redirected = true
              begin
                location = URI.parse(response.headers["location"].to_s)
              rescue URI::InvalidURIError
                raise ArgumentError, "invalid S3 redirect Location"
              end
              unless %w[http https].include?(location.scheme) && !location.host.to_s.empty?
                raise ArgumentError, "S3 redirect Location must be an absolute HTTP(S) URL"
              end
              if payload.size > 0 && (request.model.verb != "PUT" || uri.authority != location.authority || uri.scheme != location.scheme)
                raise ArgumentError, "unsupported S3 redirect for a request body outside a same-origin PUT"
              end
              unless uri.hostname.include?("fips")
                uri = location
                pairs = []
              end
              reader.reset_target
              next
            end
            throttled = @policy.throttled?(error.code, response.status_code)
            network = Shapes::NETWORK_CODES.include?(error.code)
            skew = @policy.correct_clock(error.code, response.headers, uri.hostname)
            retry_after = response.headers["x-amz-retry-after"]
            @policy.record(throttled)
            raise error unless attempt < attempts && (skew || throttled || response.status_code.between?(500, 599) || Shapes::RETRY_CODES.include?(error.code))
            cost = @policy.checkout(network, throttled)
            raise error if cost.zero?
          rescue Plugins::NonRetryableStreamingError => error
            raise reader.callback_failure || error
          rescue Seahorse::Client::NetworkingError => error
            raise reader.callback_failure if reader.callback_failure
            @policy.record(false)
            raise error if attempt >= attempts
            cost = @policy.checkout(true, false)
            raise error if cost.zero?
          rescue IOError, SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError, Net::HTTPFatalError => error
            @policy.record(false)
            if attempt >= attempts || reader.delivered_range_block? || reader.cannot_reset? ||
               error.is_a?(ResponseReader::InvalidResume)
              raise Seahorse::Client::NetworkingError.new(error)
            end
            cost = @policy.checkout(true, false)
            raise Seahorse::Client::NetworkingError.new(error) if cost.zero?
            if reader.resumable?
              if reader.callback? && !resume_at && !error.is_a?(Seahorse::Client::NetHttp::Handler::TruncatedBodyError)
                raise Plugins::NonRetryableStreamingError.new(error)
              end
              unless reader.etag && reader.etag.match?(/\A"[^"\x00-\x20\x7f]*"\z/) && reader.remaining?
                raise Seahorse::Client::NetworkingError.new(ResponseReader::InvalidResume.new("resumed GET requires an ETag and original length"))
              end
              headers["if-match"] = reader.etag
              resume_at = reader.received
              headers["range"] = "bytes=#{resume_at}-"
            end
          end
          reader.reset_target
          @policy.backoff(attempt, throttled, retry_after)
          attempt += 1
        end
      ensure
        reader.close if reader
        payload.close if payload
      end

      private

      def build_request(method, uri, pairs, headers, payload)
        if uri.scheme != "https" && headers.keys.any? { |k| k.end_with?("customer-key") }
          raise ArgumentError, "S3 customer encryption keys require an HTTPS endpoint"
        end
        path = uri.path.empty? ? "/" : uri.path
        query = pairs.map { |p| p[1].nil? ? Signer.escape(p[0]) : Signer.query([p]) }.join("&")
        route = uri.query ? path + "?" + uri.query : path + (query.empty? ? "" : "?" + query)
        signed = headers.merge("host" => uri.authority)
        # Net::HTTP manages framing. Content-Length is outside the SDK signing set.
        signed.delete("content-length")
        @signer.authorize(method, path, pairs, signed, payload.sha256, @policy.signing_time(uri.hostname), uri.query)
        req = case method
              when "HEAD" then Net::HTTP::Head.new(route)
              when "GET" then Net::HTTP::Get.new(route)
              when "PUT" then Net::HTTP::Put.new(route)
              when "POST" then Net::HTTP::Post.new(route)
              when "DELETE" then Net::HTTP::Delete.new(route)
              else raise ArgumentError, "unsupported HTTP method #{method}"
              end
        signed.each { |k, v| req[k] = v }
        req["accept-encoding"] = "identity"
        if method == "PUT" || method == "POST"
          wait = @config.http_continue_timeout
          payload.attach(req, wait && wait > 0 && !@config.use_accelerate_endpoint)
        end
        req
      end
    end
  end
end
