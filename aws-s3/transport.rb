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

      def initialize(body, calculate_checksum)
        @text = ""
        @file = nil
        @owned = nil
        @reopened = nil
        if (body.is_a?(File) || body.is_a?(Tempfile)) && body.closed?
          @reopened = File.open(body.path, "rb")
          body = @reopened
        end
        regular = body.is_a?(File) && body.stat.file?
        rewindable = regular || body.is_a?(StringIO) || body.is_a?(Tempfile)
        if rewindable && !body.pos.zero? && !calculate_checksum
          raise ArgumentError, "rewind a positioned upload body or request an automatic checksum"
        end
        if body.is_a?(String)
          @text = body
          @size = body.bytesize
          @sha256 = OpenSSL::Digest::SHA256.hexdigest(body)
        elsif regular
          @file = body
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
          body.rewind if rewindable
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

      def checksum(algorithm)
        unless %w[CRC32 SHA1 SHA256].include?(algorithm)
          if %w[CRC32C CRC64NVME].include?(algorithm)
            raise ArgumentError, "CRC32C and CRC64NVME requires CRT support - install the aws-crt gem"
          end
          raise ArgumentError, "#{algorithm} is not a supported checksum algorithm."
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
              payload.sent
              wire = reader.read(res, resume_at)
            end
            reader.finish(wire)
            @policy.success(cost)
            return wire
          rescue Errors::ServiceError => error
            response = context.http_response
            if resume_at && response.status_code == 412 && !request.headers["if-match"]
              raise Seahorse::Client::NetworkingError.new(error)
            end
            if response.status_code == 307 && @config.follow_redirects && !redirected && response.headers["location"]
              redirected = true
              begin
                location = URI.parse(response.headers["location"])
              rescue URI::InvalidURIError
                raise ArgumentError, "invalid S3 redirect Location"
              end
              unless %w[http https].include?(location.scheme) && !location.host.to_s.empty?
                raise ArgumentError, "S3 redirect Location must be an absolute HTTP(S) URL"
              end
              unless uri.hostname.include?("fips")
                uri = location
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
            if attempt >= attempts || reader.delivered_range_block? || reader.cannot_reset? ||
               error.is_a?(ResponseReader::InvalidResume) || error.is_a?(OpenSSL::SSL::SSLError)
              raise Seahorse::Client::NetworkingError.new(error)
            end
            cost = @policy.checkout(true, false)
            raise Seahorse::Client::NetworkingError.new(error) if cost.zero?
            if reader.resumable?
              if reader.callback? && !resume_at && !error.is_a?(Seahorse::Client::NetHttp::Handler::TruncatedBodyError)
                raise Plugins::NonRetryableStreamingError.new(error)
              end
              headers["if-match"] ||= reader.etag
              unless headers["if-match"] && reader.remaining?
                raise Seahorse::Client::NetworkingError.new(ResponseReader::InvalidResume.new("resumed GET requires an ETag and original length"))
              end
              resume_at = reader.received
              headers["range"] = "bytes=#{resume_at}-"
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
