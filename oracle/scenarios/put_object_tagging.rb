module Scenarios
  def self.put_object_tagging(c)
    tags = [{key: "hue", value: "deep blue"}, {key: "empty", value: ""}]
    r = c.put_object_tagging(bucket: bucket, key: key, version_id: version, tagging: {tag_set: tags})
    got = c.get_object_tagging(bucket: bucket, key: key, version_id: version)
    row("stored tags", [status(r), got.tag_set.map { |t| [t.key, t.value] }.sort])
  end
end
