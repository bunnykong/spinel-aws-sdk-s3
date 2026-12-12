# CRuby test peer. Every listener and redirect stays on an ephemeral loopback port.
require "socket"
require "openssl"
require "uri"
require "digest"
require "json"

class ConformancePeer
  attr_reader :requests, :endpoint, :closed_endpoint, :stalled_endpoint, :ca_file

  def initialize(tls_dir: nil, stalled_tls: false, verify_signatures: false)
    @verify_signatures = verify_signatures
    if verify_signatures
      gem "aws-sigv4", "1.12.1"
      require "aws-sigv4"
    end
    @requests = []
    @counts = Hash.new(0)
    @server = TCPServer.new("127.0.0.1", 0)
    @endpoint = "http://127.0.0.1:#{@server.local_address.ip_port}"
    closed = TCPServer.new("127.0.0.1", 0)
    @closed_endpoint = "http://127.0.0.1:#{closed.local_address.ip_port}"
    closed.close
    @workers = []
    listener = @server
    if tls_dir
      key = OpenSSL::PKey::RSA.new(2048)
      cert = OpenSSL::X509::Certificate.new
      cert.version, cert.serial = 2, 1
      cert.subject = cert.issuer = OpenSSL::X509::Name.parse("/CN=orchard loopback")
      cert.public_key = key.public_key
      cert.not_before, cert.not_after = Time.now - 60, Time.now + 3600
      ef = OpenSSL::X509::ExtensionFactory.new
      ef.subject_certificate = ef.issuer_certificate = cert
      cert.add_extension(ef.create_extension("basicConstraints", "CA:TRUE", true))
      cert.add_extension(ef.create_extension("subjectAltName", "IP:127.0.0.1"))
      cert.sign(key, OpenSSL::Digest.new("SHA256"))
      @ca_file = File.join(tls_dir, "local-ca.pem")
      File.write(@ca_file, cert.to_pem)
      ctx = OpenSSL::SSL::SSLContext.new
      ctx.cert, ctx.key = cert, key
      listener = OpenSSL::SSL::SSLServer.new(@server, ctx)
      @endpoint = @endpoint.sub("http:", "https:")
    end
    if stalled_tls
      @stalled = TCPServer.new("127.0.0.1", 0)
      @stalled_endpoint = "https://127.0.0.1:#{@stalled.local_address.ip_port}"
      @stall_thread = Thread.new do
        loop do
          socket = @stalled.accept
          @workers << Thread.new(socket) { |client| sleep 1.0; client.close }
        end
      rescue IOError, Errno::EBADF
        raise unless @stalled.closed?
      end
    end
    @thread = Thread.new do
      loop do
        begin
          socket = listener.accept
        rescue OpenSSL::SSL::SSLError
          next  # A client testing an unusable CA can reject the handshake.
        end
        @workers << Thread.new(socket) do |s|
          begin
            serve(s)
          rescue Errno::EPIPE, Errno::ECONNRESET
            # Expected after the client has reached its read timeout.
          ensure
            s.close
          end
        end
      end
    rescue IOError, Errno::EBADF
      raise unless @server.closed?
    end
  end

  def close
    @server.close
    @stalled&.close
    @stall_thread&.value
    @thread.value
    @workers.each(&:value)
  end

  def serve(s)
    first = s.gets
    return unless first
    method, route = first.split
    headers = {}
    while (line = s.gets) && line != "\r\n"
      k, v = line.split(":", 2)
      headers[k.downcase] = v.strip.force_encoding(Encoding::UTF_8)
    end
    label = URI.parse(route).path.split("/")[1]
    s.write("HTTP/1.1 100 Continue\r\n\r\n") if headers["expect"]&.downcase == "100-continue"
    count = @counts[label] += 1
    length = headers.fetch("content-length", "0").to_i
    early = label.start_with?("replay-") && count == 1
    body = s.read(early ? [length, 8192].min : length).to_s
    visible = headers.reject { |k,_| %w[authorization user-agent host amz-sdk-invocation-id amz-sdk-request
                                        accept accept-encoding connection].include?(k) }
    @requests << {"label" => label, "attempt" => count, "method" => method, "route" => route, "headers" => visible,
                  "credential_id" => headers["authorization"].to_s[/Credential=([^\/ ,]+)/, 1],
                  "signed" => headers["authorization"].to_s[/SignedHeaders=([^,]+)/, 1],
                  "bytes" => body.bytesize, "sha256" => Digest::SHA256.hexdigest(body)}
    @requests.last["xml"] = body.dup.force_encoding(Encoding::UTF_8) if body.start_with?("<") && body.bytesize < 2200
    if @verify_signatures
      row = @requests.last
      authorized = headers.fetch("authorization")
      secret, token = {"fixture" => ["local-test-only", "token/+= space"],
                       "object-id" => ["object-secret", "object-session"]}.fetch(row["credential_id"])
      signer = Aws::Sigv4::Signer.new(region: "eu-west-2", service: "s3", access_key_id: row["credential_id"],
                                      secret_access_key: secret, session_token: token, normalize_path: false, uri_escape_path: false)
      signed_fields = row.fetch("signed").split(";").to_h { |k| [k, headers.fetch(k)] }
      expected = signer.sign_request(http_method: method, url: @endpoint + route, headers: signed_fields, body: body)
      row["signature_matches_gem"] = expected.headers.fetch("authorization") == authorized
      row["payload_hash_matches"] = headers["x-amz-content-sha256"] == Digest::SHA256.hexdigest(body)
    end
    return if early
    reply = response(label, count, method, route, headers)
    return unless reply
    status, fields, data = reply
    chunked = fields["Transfer-Encoding"] == "chunked"
    fields = {"Connection" => "close"}.merge(fields)
    fields["Content-Length"] ||= data.bytesize.to_s unless chunked
    s.write("HTTP/1.1 #{status} Test\r\n")
    fields.each { |k,v| s.write("#{k}: #{v}\r\n") }
    s.write("\r\n")
    unless method == "HEAD" || [204, 304].include?(status)
      s.write(chunked ? "#{data.bytesize.to_s(16)}\r\n#{data}\r\n0\r\n\r\n" : data)
    end
  end

  def failure(code, status)
    [status, {"Content-Type" => "application/xml"}, "<Error><Code>#{code}</Code><Message>fixture message</Message></Error>"]
  end

  def response(label, count, method, route, headers)
    case label
    when /\Astatus-(\d+)/
      return [$1.to_i, {}, ""]
    when /\Axml-(\w+)-(\d+)/
      return failure($1, $2.to_i)
    when /\Aembedded-/
      return failure("InvalidRequest", 200)
    when /\Aemptyxml-/
      return [200, {}, ""]
    when /\Apartialxml-/
      return [200, {}, '<CopyObjectResult><ETag>"abc"</ETag>']
    when /\Aretry-([A-Za-z0-9]+)-(\d+)-(\d+)/
      code, status, fail_count = $1, $2.to_i, $3.to_i
      return failure(code, status) if count <= fail_count
    when /\Areplay-/
      return [200, {"ETag" => '"stored"'}, ""]
    when /\Aredirect-(true|false|default)/
      return [307, {"Location" => @endpoint + "/arrived/bucket/key"}, ""]
    when "ignored-resume"
      return [200, {"Content-Length" => "8", "ETag" => '"stable"'}, "half"] if count == 1
      return [200, {"ETag" => '"stable"'}, "halfDONE"]
    when /\Ashort-range-/
      return [206, {"Content-Length" => "8", "Content-Range" => "bytes 0-7/8"}, "half"]
    when /\Ashort-/
      return [200, {"Content-Length" => "8"}, "half"]
    when /\Aresume-/
      return [200, {"Content-Length" => "8", "ETag" => '"stable"'}, "half"] if count == 1
      return [206, {"Content-Range" => "bytes 4-7/8", "ETag" => '"stable"'}, "DONE"] if headers["range"] == "bytes=4-"
      return [200, {}, "halfDONE"]
    when /\Adenied-/
      return failure("NoSuchKey", 404)
    when /\Areadtimeout-/
      sleep 0.8
    when /\Adigest-(CRC32|CRC32C|CRC64NVME|SHA1|SHA256)-(valid|mismatch)/
      name, valid = $1, $2 == "valid"
      text = "123456789"
      hex = {"CRC32" => "cbf43926", "CRC32C" => "e3069283", "CRC64NVME" => "ae8b14860a799888",
             "SHA1" => Digest::SHA1.hexdigest(text), "SHA256" => Digest::SHA256.hexdigest(text)}.fetch(name)
      expected = [hex].pack("H*")
      expected.setbyte(0, expected.getbyte(0) ^ 1) unless valid
      return [200, {"x-amz-checksum-" + name.downcase => [expected].pack("m0")}, text]
    when "version-pages"
      first = !route.include?("key-marker=")
      marker = first ? "<NextKeyMarker>x%2B</NextKeyMarker><NextVersionIdMarker>ID%2F</NextVersionIdMarker>" : ""
      return [200, {}, "<ListVersionsResult><IsTruncated>#{first}</IsTruncated>#{marker}" +
        "<Version><Key>#{first ? 'one' : 'two'}</Key></Version></ListVersionsResult>"]
    when /\Achecksum-get-(valid|mismatch)/
      require "base64"
      checksum = Base64.strict_encode64(Digest::SHA256.digest($1 == "valid" ? "payload" : "other"))
      return [200, {"x-amz-checksum-sha256" => checksum}, "payload"]
    when /\Achecksum-put-/
      return [200, {"ETag" => '"stored"'}, ""]
    when /\Achunked-content/ # A normal response the SDK must hand to the caller as stored bytes.
      require "zlib"
      require "stringio"
      encoded = StringIO.new("".b)
      gz = Zlib::GzipWriter.new(encoded)
      gz.mtime = 0
      gz.write("compressed object bytes")
      gz.close
      return [200, {"Content-Encoding" => "gzip"}, encoded.string]
    when /\Asparse-(.+)/
      return [200, {}, $1 == "get_object" ? "" : "<Empty/>"]
    when /\Asurface-(.+)/
      @shapes ||= JSON.parse(File.read(File.join(__dir__, "responses.json")))
      return @shapes.fetch($1)
    when /\Ainput-(\w+)--/
      op = $1
      return [200, {}, "payload"] if op == "get_object"
      @shapes ||= JSON.parse(File.read(File.join(__dir__, "responses.json")))
      return @shapes.fetch(op)
    when /\Aquiet-(true|false)/
      deleted = label == "quiet-false" ? "<Deleted><Key>a</Key><VersionId>null</VersionId></Deleted>" : ""
      return [200, {}, "<DeleteResult>#{deleted}<Error><Key>b</Key><Code>AccessDenied</Code><Message>locked</Message></Error></DeleteResult>"]
    when /\Aconditional-/
      return [200, {}, "<DeleteResult><Deleted><Key>object</Key></Deleted></DeleteResult>"]
    when "values-tags"
      return [200, {}, "<Tagging xmlns='http://s3.amazonaws.com/doc/2006-03-01/'><TagSet>" +
        "<Tag><Key>a&amp;b</Key><Value>&lt;fine&gt; + % Ω</Value></Tag>" +
        "<Tag><Key>empty</Key><Value/></Tag><Tag><Key>numeric</Key><Value>&#x41;&#13;&#10;end</Value></Tag>" +
        "<Tag><Key>cdata</Key><Value>a<![CDATA[<&>]]>z</Value></Tag></TagSet></Tagging>"]
    when "values-v2"
      return [200, {}, "<ListBucketResult><Contents><Key/><Size>0</Size></Contents></ListBucketResult>"]
    when "values-times", "values-bad-time"
      times = ["2024-02-29T17:26:27.193Z", "2025-12-31T23:59:59Z", "2026-01-01T03:30:00+03:30",
               "2026-01-01T00:00:00.123456789Z", "Thu, 01 Jan 2026 00:00:00 GMT", "1735787045.125"]
      times = ["not-a-date"] if label == "values-bad-time"
      entries = times.map { |t| "<Contents><LastModified>#{t}</LastModified></Contents>" }.join
      return [200, {}, "<ListBucketResult>#{entries}</ListBucketResult>"]
    when /\Avalues-versions/
      marker = label.end_with?("noecho") ? "" : "<EncodingType>url</EncodingType>"
      return [200, {}, "<ListVersionsResult>#{marker}<NextKeyMarker>%2B%20x</NextKeyMarker>" +
        "<Version><Key>v%2B%20x</Key><VersionId>null</VersionId><Size>0</Size></Version></ListVersionsResult>"]
    when /\Avalidate-/
      return [200, {}, "<Response/>"]
    when /\Alist-/
      if label.include?("versions")
        return [200, {}, "<ListVersionsResult><IsTruncated>false</IsTruncated></ListVersionsResult>"]
      end
      return [200, {}, "<ListBucketResult><IsTruncated>false</IsTruncated><KeyCount>0</KeyCount></ListBucketResult>"]
    when /\Apage-/
      more = !route.include?("continuation-token=")
      return [200, {}, "<ListBucketResult><IsTruncated>#{more}</IsTruncated>#{more ? '<NextContinuationToken>x+/=</NextContinuationToken>' : ''}<Contents><Key>#{more ? 'first' : 'second'}</Key></Contents></ListBucketResult>"]
    when /\Acopy-/
      return [200, {}, '<CopyObjectResult><ETag>"copied"</ETag></CopyObjectResult>']
    when /\Abytes-/, "arrived", /\Areadtimeout-/
      # Default response below.
    end
    data = "body\x00end".b
    fields = {"ETag" => '"sample"', "x-amz-version-id" => "null", "X-Amz-Meta-MiXeD" => "blue",
              "Last-Modified" => "Tue, 04 Mar 2025 05:06:07 GMT", "Content-Type" => "application/octet-stream"}
    if (m = headers["range"].to_s.match(/\Abytes=(\d+)-(\d+)\z/))
      from, to = m[1].to_i, m[2].to_i
      return [206, fields.merge("Content-Range" => "bytes #{from}-#{to}/#{data.bytesize}"), data.byteslice(from..to)]
    end
    [200, fields, data]
  end
end
