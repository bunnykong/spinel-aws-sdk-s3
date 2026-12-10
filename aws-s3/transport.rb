# frozen_string_literal: true

require "net/http"
require "openssl"
require "stringio"
require "tempfile"
require "base64"
require "zlib"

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
        if body.is_a?(String)
          @text = body
          @size = body.bytesize
          @sha256 = OpenSSL::Digest::SHA256.hexdigest(body)
        elsif body.is_a?(File) && body.stat.file?
          @file = body
          check_position(body.pos)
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
          check_position(body.pos) if body.is_a?(StringIO) || body.is_a?(Tempfile)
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

      def check_position(position)
        return if position == 0
        # The SDK declares the full IO size. A suffix would be a different
        # object, so detect the short body before writing any bytes to S3.
        raise Seahorse::Client::NetworkingError.new(EOFError.new("rewind the upload body before sending it"))
      end

      def checksum(algorithm)
        return Base64.strict_encode64([@sha256].pack("H*")) if algorithm == "SHA256"
        unless %w[CRC32 SHA1].include?(algorithm)
          raise ArgumentError, "supply a precomputed checksum for #{algorithm}"
        end
        digest = OpenSSL::Digest.new("SHA1") if algorithm == "SHA1"
        crc = 0
        if @file
          @file.rewind
          while (part = @file.read(CHUNK)) && !part.empty?
            if digest
              digest.update(part)
            else
              crc = Zlib.crc32(part, crc)
            end
          end
        elsif digest
          digest.update(@text)
        else
          crc = Zlib.crc32(@text)
        end
        Base64.strict_encode64(digest ? digest.digest : [crc].pack("N"))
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
        if @owned
          @owned.close
          File.unlink(@owned.path)
        end
      end
    end

    # A file can start over in a fresh temporary file. A caller's block may
    # already have acted on a chunk, so track delivery over all attempts.
    class ResponseReader
      attr_reader :delivered, :caller_error

      def initialize(target, consumer)
        @target = target
        @consumer = consumer
        @delivered = false
        @caller_error = false
      end

      def read(res, method, xml)
        status = res.code.to_i
        success = status.between?(200, 299)
        fields = {}
        res.each_header { |k, v| fields[k] = v }
        output = StringIO.new("".b)
        wire = HttpResponse.new(status, fields, output, nil)
        temp = Tempfile.create("s3-download", File.dirname(@target), binmode: true) if success && @target
        unless method == "HEAD" || status == 204 || status == 304
          received = 0
          res.read_body do |chunk|
            received += chunk.bytesize
            if success && @consumer
              forward(chunk)
            elsif temp
              temp.write(chunk)
            else
              output.write(chunk)
            end
          end
          # temporary: Spinel gap 4 (SPINEL-GAPS.md)
          if fields["content-length"] && received != fields["content-length"].to_i
            raise EOFError, "received #{received} of #{fields['content-length']} bytes"
          end
        end
        output.rewind
        wire.root = xml_root(output.string, success) if xml || !success
        raise Errors.from_response(status, wire.root, Context.new(wire)) unless success
        if xml && wire.root && wire.root.name == "Error"
          # S3 can finish a copy or completion with an error after sending
          # its 200 header. The SDK presents a 500 in the error context.
          wire.status_code = 500
          raise Errors.from_response(500, wire.root, Context.new(wire))
        end
        if temp
          temp.close
          File.rename(temp.path, @target)
          temp = nil
          wire.body = File.open(@target, "rb")
        end
        wire
      ensure
        if temp
          temp.close unless temp.closed?
          File.unlink(temp.path) if File.exist?(temp.path)
        end
      end

      private

      def forward(chunk)
        @delivered = true
        @consumer.call(chunk)
      rescue StandardError
        @caller_error = true
        raise
      end

      def xml_root(text, success)
        raw = text.lstrip
        REXML::Document.new(raw).root if raw.start_with?("<")
      rescue REXML::ParseException
        raise if success
        nil
      end
    end

    class Transport
      def initialize(signer, open_timeout, read_timeout, attempts, ca_bundle)
        @signer = signer
        @open_timeout = open_timeout
        @read_timeout = read_timeout
        @attempts = attempts
        @store = nil
        if ca_bundle
          # temporary: Spinel gap 3 (SPINEL-GAPS.md)
          @store = OpenSSL::X509::Store.new
          certs = File.read(ca_bundle).scan(/-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----/m)
          raise ArgumentError, "CA bundle contains no certificates" if certs.empty?
          certs.each { |pem| @store.add_cert(OpenSSL::X509::Certificate.new(pem)) }
        end
      end

      def connection(uri)
        # temporary: Spinel gap 1 (SPINEL-GAPS.md)
        http = Net::HTTP.new(uri.hostname, uri.port, nil)
        http.max_retries = 0
        http.open_timeout = @open_timeout
        http.read_timeout = @read_timeout
        if uri.scheme == "https"
          http.use_ssl = true
          http.verify_mode = OpenSSL::SSL::VERIFY_PEER
          http.cert_store = @store if @store
        end
        http
      end

      def request(method, address, pairs, headers, body, xml, target = nil, &consumer)
        payload = Payload.new(body)
        algorithm = headers["x-amz-sdk-checksum-algorithm"]
        if algorithm
          field = "x-amz-checksum-" + algorithm.downcase
          headers[field] ||= payload.checksum(algorithm)
        end
        uri = URI.parse(address)
        path = uri.path.empty? ? "/" : uri.path
        authority = uri.host
        authority += ":" + uri.port.to_s if uri.port != uri.default_port
        query = Signer.query(pairs)
        route = path + (query.empty? ? "" : "?" + query)
        attempt = 0
        reader = ResponseReader.new(target, consumer)
        loop do
          attempt += 1
          begin
            signed = headers.merge("host" => authority)
            @signer.authorize(method, path, pairs, signed, payload.sha256, Time.now)
            req = build_request(method, route, signed, payload)
            wire = nil
            connection(uri).request(req) { |res| wire = reader.read(res, method, xml) }
            return wire
          rescue Errors::ServiceError => error
            raise if reader.caller_error || reader.delivered || attempt >= @attempts
            status = error.context.http_response.status_code
            throttled = %w[SlowDown Throttling ThrottlingException RequestLimitExceeded RequestTimeout].include?(error.code)
            raise unless status.between?(500, 599) || status == 429 || throttled || error.code == "InternalError"
          rescue IOError, SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError => error
            raise if reader.caller_error
            if attempt >= @attempts || reader.delivered || error.is_a?(OpenSSL::SSL::SSLError)
              raise Seahorse::Client::NetworkingError.new(error)
            end
          end
          sleep(rand * [0.05 * (2 ** [attempt - 1, 8].min), 5.0].min)
        end
      ensure
        payload.close if payload
      end

      private

      def build_request(method, route, signed_headers, payload)
        req = case method
              when "HEAD" then Net::HTTP::Head.new(route)
              when "GET" then Net::HTTP::Get.new(route)
              when "PUT" then Net::HTTP::Put.new(route)
              when "POST" then Net::HTTP::Post.new(route)
              when "DELETE" then Net::HTTP::Delete.new(route)
              else raise ArgumentError, "unknown HTTP method"
              end
        signed_headers.each { |k, v| req[k] = v }
        req["accept-encoding"] = "identity"
        payload.attach(req) if method == "PUT" || method == "POST"
        req
      end
    end
  end
end
