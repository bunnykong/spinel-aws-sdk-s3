module Scenarios
  def self.get_object_tagging(c)
    r = c.get_object_tagging(bucket: bucket, key: "fixtures/tagged", version_id: ENV.fetch("S3_TAG_VERSION"))
    row("tags", [status(r), r.version_id, r.tag_set.map { |t| [t.key, t.value] }.sort])
  end
end
