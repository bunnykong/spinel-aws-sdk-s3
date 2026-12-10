module Scenarios
  def self.put_object(c)
    old = c.put_object(bucket: bucket, key: "writes/bytes", body: "first", if_none_match: "*")
    failure("PreconditionFailed") { c.put_object(bucket: bucket, key: "writes/bytes", body: "second", if_none_match: "*") }
    r = c.put_object(bucket: bucket, key: "writes/bytes", body: small, if_match: old.etag,
                     content_type: "application/x-river", cache_control: "no-cache", metadata: {"hue" => "violet"},
                     checksum_sha256: Base64.strict_encode64(OpenSSL::Digest::SHA256.digest(small)))
    stored = c.get_object(bucket: bucket, key: "writes/bytes", version_id: r.version_id)
    check("version resolves", !r.version_id.to_s.empty? && r.version_id == stored.version_id)
    row("write", [status(r), r.etag, stored.content_type, stored.metadata.sort, OpenSSL::Digest::SHA256.hexdigest(stored.body.read)])
    cursor_client = ScenarioClient.make(ENV.fetch("S3_ENDPOINT"), ENV.fetch("AWS_CA_BUNDLE"), read_timeout: 1)
    path = File.join(ENV.fetch("S3_DIR"), "cursor.bin")
    File.binwrite(path, small)
    File.open(path, "rb") do |file|
      [file, StringIO.new(small)].each do |io|
        io.seek(3)
        begin
          cursor_client.put_object(bucket: bucket, key: "writes/bytes", body: io)
          raise "positioned upload replaced the object"
        rescue Seahorse::Client::NetworkingError, ArgumentError => error
          retained = c.head_object(bucket: bucket, key: "writes/bytes")
          check("positioned upload preserved current version", retained.version_id == r.version_id)
          if defined?(Aws::S3::Payload)
            check("positioned body rejected before sending", error.is_a?(ArgumentError) && io.pos == 3)
          else
            check("SDK observed incomplete upload", error.is_a?(Seahorse::Client::NetworkingError) && io.pos == small.bytesize)
          end
          row("positioned IO preserved stored version", [retained.etag, retained.version_id == r.version_id])
        end
      end
    end
    encrypted = c.put_object(bucket: bucket, key: "writes/encrypted", body: small, server_side_encryption: "AES256")
    decrypted = c.get_object(bucket: bucket, key: "writes/encrypted", version_id: encrypted.version_id)
    check("server-side encryption", decrypted.context.http_response.headers["x-amz-server-side-encryption"] == "AES256")
    row("SSE-S3", [status(encrypted), decrypted.context.http_response.headers["x-amz-server-side-encryption"],
                   OpenSSL::Digest::SHA256.hexdigest(decrypted.body.read)])
    File.open(File.join(ENV.fetch("S3_DIR"), "twenty.bin"), "rb") do |io|
      uploaded = c.put_object(bucket: bucket, key: "writes/large", body: io)
      head = c.head_object(bucket: bucket, key: "writes/large", version_id: uploaded.version_id)
      dest = File.join(ENV.fetch("S3_DIR"), "uploaded.bin")
      copy = c.get_object(bucket: bucket, key: "writes/large", version_id: uploaded.version_id, response_target: dest)
      copy.body.close
      row("uploaded SHA-256", [OpenSSL::Digest::SHA256.file(dest).hexdigest])
      row("file upload", [status(uploaded), uploaded.etag, head.content_length, head.version_id == uploaded.version_id])
    end
  end
end
