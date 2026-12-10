# frozen_string_literal: true

require "net/http"
require "openssl"
require "stringio"
require "tempfile"
require "base64"
require_relative "streaming"
require_relative "retries"

module Aws
  module S3
    # A signed upload must be repeatable. Keep regular files on disk and spool
    # other streams once so their first byte can be sent again after a retry.
    class Payload
      attr_reader :size, :sha256
      CHUNK = 64 * 1024

      def initialize(body)
        @text = ""
        @file = nil
        @owned = nil
        @reopened = nil
        if (body.is_a?(File) || body.is_a?(Tempfile)) && body.closed?
          @reopened = File.open(body.path, "rb")
          body = @reopened
        end
        if body.is_a?(String)
          @text = body
          @size = body.bytesize
          @sha256 = OpenSSL::Digest::SHA256.hexdigest(body)
        elsif body.is_a?(File) && body.stat.file?
          @file = body
          check_position(body)
          @size = body.size
          digest = OpenSSL::Digest.new("SHA256")
          offset = 0
          # temporary: Spinel gap 5 (SPINEL-GAPS.md)
          while offset < @size
            chunk = body.pread([CHUNK, @size - offset].min, offset)
            digest.update(chunk)
            offset += chunk.bytesize
          end
          @sha256 = digest.hexdigest
        else
          check_position(body) if body.is_a?(StringIO) || body.is_a?(Tempfile)
          @owned = Tempfile.create("s3-upload", binmode: true)
          @file = @owned
          digest = OpenSSL::Digest.new("SHA256")
          @size = 0
          while (chunk = body.read(CHUNK)) && !chunk.empty?
            digest.update(chunk)
            @owned.write(chunk)
            @size += chunk.bytesize
          end
          @sha256 = digest.hexdigest
        end
      rescue StandardError
        close
        raise
      end

      def check_position(io)
        return if io.pos.zero?
        # The SDK declares the full IO size. A suffix would be a different
        # object, so detect the short body before writing any bytes to S3.
        io.seek(0, IO::SEEK_END)
        raise Seahorse::Client::NetworkingError.new(EOFError.new("rewind the upload body before sending it"))
      end

      def checksum(algorithm)
        unless %w[CRC32 SHA1 SHA256].include?(algorithm)
          raise ArgumentError, "unsupported upload checksum #{algorithm.inspect}; supply a precomputed checksum"
        end
        return Base64.strict_encode64([@sha256].pack("H*")) if algorithm == "SHA256"
        digest = Checksum.new(algorithm)
        if @file
          @file.rewind
          while (part = @file.read(CHUNK)) && !part.empty?
            digest.update(part)
          end
        else
          digest.update(@text)
        end
        digest.encoded
      end

      def sent
        # temporary: Spinel gap 6 (SPINEL-GAPS.md)
        return unless @file
        return if @owned
        @file.seek(@size, IO::SEEK_SET)
        nil
      end

      def attach(req)
        req["content-length"] = @size.to_s
        if @file
          @file.rewind
          req.body_stream = @file
        else
          req.body = @text
        end
      end

      def close
        @reopened.close if @reopened
        if @owned
          @owned.close
          File.unlink(@owned.path)
        end
      end
    end

    class Transport
      def initialize(signer, config)
        @signer = signer
        @config = config
        @policy = RetryPolicy.new(config)
        @store = nil
        if config.ssl_ca_bundle
          # temporary: Spinel gap 3 (SPINEL-GAPS.md)
          @store = OpenSSL::X509::Store.new
          certs = File.read(config.ssl_ca_bundle).scan(/-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----/m)
          raise ArgumentError, "CA bundle contains no certificates" if certs.empty?
          certs.each { |pem| @store.add_cert(OpenSSL::X509::Certificate.new(pem)) }
        end
      end

      def connection(uri)
        # temporary: Spinel gap 1 (SPINEL-GAPS.md)
        http = Net::HTTP.new(uri.hostname, uri.port, nil)
        http.max_retries = 0
        http.open_timeout = @config.http_open_timeout
        http.read_timeout = @config.http_read_timeout
        if uri.scheme == "https"
          http.use_ssl = true
          http.verify_mode = OpenSSL::SSL::VERIFY_PEER
          http.cert_store = @store if @store
        end
        http
      end

      def request(request, address, context, target = nil, &consumer)
        uri = URI.parse(address)
        headers = request.headers.dup
        payload = Payload.new(request.body)
        if headers["content-length"] && headers["content-length"].to_i != payload.size
          raise ArgumentError, "content_length must equal the upload body size"
        end
        algorithm = headers["x-amz-sdk-checksum-algorithm"]
        if algorithm && !headers.keys.any? { |k| k.start_with?("x-amz-checksum-") }
          checksum_header = "x-amz-checksum-" + algorithm.downcase
          headers[checksum_header] ||= payload.checksum(algorithm)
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
            @policy.before_send
            req = build_request(request.model.verb, uri, pairs, headers, payload)
            wire = nil
            connection(uri).request(req) do |res|
              payload.sent
              wire = reader.read(res, resume_at)
            end
            reader.finish(wire)
            @policy.success(cost)
            return wire
          rescue Errors::ServiceError => error
            response = context.http_response
            if response.status_code == 307 && @config.follow_redirects && !redirected && response.headers["location"]
              redirected = true
              unless uri.hostname.include?("fips")
                uri = URI.join(uri.to_s, response.headers.fetch("location"))
                raise ArgumentError, "unsupported S3 redirect scheme" unless %w[http https].include?(uri.scheme)
                pairs = URI.decode_www_form(uri.query || "")
              end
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
          rescue IOError, SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError => error
            @policy.record(false)
            if attempt >= attempts || reader.delivered_range_block? || error.is_a?(OpenSSL::SSL::SSLError)
              raise Seahorse::Client::NetworkingError.new(error)
            end
            cost = @policy.checkout(true, false)
            raise Seahorse::Client::NetworkingError.new(error) if cost.zero?
            if reader.resumable?
              if error.is_a?(Seahorse::Client::NetHttp::Handler::TruncatedBodyError)
                resume_at = reader.received
                headers["range"] = "bytes=#{resume_at}-"
              elsif reader.callback?
                raise Plugins::NonRetryableStreamingError.new(error)
              else
                resume_at = nil
                headers.delete("range")
              end
            end
          end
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
        route = path + (query.empty? ? "" : "?" + query)
        signed = headers.merge("host" => uri.authority)
        # Net::HTTP manages framing. Content-Length is outside the SDK signing set.
        signed.delete("content-length")
        @signer.authorize(method, path, pairs, signed, payload.sha256, @policy.signing_time(uri.hostname))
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
        payload.attach(req) if method == "PUT" || method == "POST"
        req
      end
    end
  end
end
