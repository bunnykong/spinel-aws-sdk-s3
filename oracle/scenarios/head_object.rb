module Scenarios
  def self.head_object(c)
    r = c.head_object(bucket: bucket, key: key, version_id: version, if_match: etag, checksum_mode: "ENABLED")
    row("head", fields(r))
    row("part", fields(c.head_object(bucket: bucket, key: key, part_number: 1)))
    failure("NotFound") { c.head_object(bucket: bucket, key: "absent") }
    failure("PreconditionFailed") { c.head_object(bucket: bucket, key: key, if_match: '"other"') }
  end
end
