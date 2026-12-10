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
        @start = 0
        if body.is_a?(String)
          @text = body
          @size = body.bytesize
          @sha256 = OpenSSL::Digest::SHA256.hexdigest(body)
        elsif body.is_a?(File) && body.stat.file?
          @file = body
          @start = body.pos
          @size = body.size - @start
          digest = OpenSSL::Digest.new("SHA256")
          offset = @start
          # temporary: Spinel gap 5 (SPINEL-GAPS.md)
          while offset < @start + @size
            chunk = body.pread([CHUNK, @start + @size - offset].min, offset)
            digest.update(chunk)
            offset += chunk.bytesize
          end
          @sha256 = digest.hexdigest
        else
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

      def attach(req)
        req["content-length"] = @size.to_s
        if @file
          @file.seek(@start)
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
        uri = URI.parse(address)
        path = uri.path.empty? ? "/" : uri.path
        authority = uri.host
        authority += ":" + uri.port.to_s if uri.port != uri.default_port
        query = Signer.query(pairs).join("&")
        route = path + (query.empty? ? "" : "?" + query)
        attempt = 0
        delivered = false
        loop do
          attempt += 1
          begin
            signed = headers.merge("host" => authority)
            @signer.authorize(method, path, pairs, signed, payload.sha256, Time.now)
            req = case method
                  when "HEAD" then Net::HTTP::Head.new(route)
                  when "GET" then Net::HTTP::Get.new(route)
                  when "PUT" then Net::HTTP::Put.new(route)
                  when "POST" then Net::HTTP::Post.new(route)
                  when "DELETE" then Net::HTTP::Delete.new(route)
                  else raise ArgumentError, "unknown HTTP method"
                  end
            signed.each { |k, v| req[k] = v }
            req["accept-encoding"] = "identity"
            payload.attach(req) if method == "PUT" || method == "POST"
            wire = HttpResponse.new
            connection(uri).request(req) do |res|
              status = res.code.to_i
              fields = {}
              res.each_header { |k, v| fields[k] = v }
              wire.status_code = status
              wire.headers = fields
              success = status.between?(200, 299)
              output = StringIO.new("".b)
              temp = Tempfile.create("s3-download", File.dirname(target), binmode: true) if success && target
              received = 0
              unless method == "HEAD" || status == 204 || status == 304
                res.read_body do |chunk|
                  received += chunk.bytesize
                  if success && consumer
                    delivered = true
                    consumer.call(chunk)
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
              wire.body = output
              if xml || !success
                raw = output.string
                wire.root = REXML::Document.new(raw).root unless raw.strip.empty? || !raw.lstrip.start_with?("<")
              end
              if !success || (xml && wire.root && wire.root.name == "Error")
                raise Errors.from_response(status, wire.root, Context.new(wire))
              end
              if temp
                temp.close
                File.rename(temp.path, target)
                wire.body = File.open(target, "rb")
              end
            ensure
              if temp
                temp.close unless temp.closed?
                File.unlink(temp.path) if File.exist?(temp.path)
              end
            end
            return wire
          rescue Errors::ServiceError => error
            status = error.context.http_response.status_code
            throttled = %w[SlowDown Throttling ThrottlingException RequestLimitExceeded RequestTimeout].include?(error.code)
            raise unless status >= 500 || status == 429 || throttled || error.code == "InternalError"
            raise if attempt >= @attempts || delivered
          rescue IOError, SystemCallError, SocketError, Timeout::Error
            raise if attempt >= @attempts || delivered
          end
          sleep(rand * [0.05 * (2 ** [attempt - 1, 8].min), 5.0].min)
        end
      ensure
        payload.close if payload
      end
    end
  end
end
