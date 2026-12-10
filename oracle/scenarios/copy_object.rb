module Scenarios
  def self.copy_object(c)
    r = c.copy_object(bucket: bucket, key: "writes/copy", copy_source: source, copy_source_if_match: etag,
                      metadata_directive: "REPLACE", tagging_directive: "REPLACE", tagging: "tint=blue",
                      checksum_algorithm: "SHA256", content_type: "application/x-violet")
    copy = r.copy_object_result
    head = c.head_object(bucket: bucket, key: "writes/copy", version_id: r.version_id, checksum_mode: "ENABLED")
    check("copy time matches server", copy.last_modified.to_i == head.last_modified.to_i)
    row("copy", [status(r), copy.etag, copy.checksum_crc32, copy.checksum_crc32c, copy.checksum_crc64nvme,
                 copy.checksum_sha1, copy.checksum_sha256, copy.checksum_type, head.content_type, head.etag])
    failure("PreconditionFailed") { c.copy_object(bucket: bucket, key: "writes/copy", copy_source: source, copy_source_if_match: '"other"') }
  end
end
