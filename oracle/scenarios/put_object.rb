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
    File.open(File.join(ENV.fetch("S3_DIR"), "twenty.bin"), "rb") do |io|
      uploaded = c.put_object(bucket: bucket, key: "writes/large", body: io)
      head = c.head_object(bucket: bucket, key: "writes/large", version_id: uploaded.version_id)
      row("file upload", [status(uploaded), uploaded.etag, head.content_length, head.version_id == uploaded.version_id])
    end
  end
end
