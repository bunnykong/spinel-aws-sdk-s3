require_relative "common"

p = {bucket: "bucket", key: "object"}
observe("tags/entities") do
  peer_client("values-tags").get_object_tagging(p).tag_set.map { |t| [t.key, t.value] }
end
observe("list/omitted-fields") do
  page = peer_client("values-v2").list_objects_v2(bucket: "bucket")
  item = page.contents.first
  [page.is_truncated, item.key, item.size, item.last_modified]
end
%w[values-times values-bad-time].each do |label|
  observe("list/" + label) do
    page = peer_client(label).list_objects_v2(bucket: "bucket")
    page.contents.map { |object| [object.last_modified.to_f, object.last_modified.utc?] }
  end
end
%w[echo noecho].each do |kind|
  observe("versions/" + kind) do
    page = peer_client("values-versions-" + kind).list_object_versions(bucket: "bucket", prefix: "v")
    v = page.versions.first
    [page.is_truncated, page.next_key_marker, v.key, v.version_id, v.is_latest, v.owner, v.checksum_algorithm]
  end
end
observe("list/mutable-contents") do
  page = peer_client("values-v2").list_objects_v2(bucket: "bucket")
  value = page.contents
  old = value.size
  value.clear
  [old, page.contents.size, value.equal?(page.contents)]
end
observe("headers/mutable-metadata") do
  r = peer_client("bytes-metadata").head_object(p)
  m = r.metadata
  m["local"] = "changed"
  [r.metadata["local"], m.equal?(r.metadata)]
end
observe("metadata-result-object-index") do
  r = peer_client("bytes-detail").get_object(p)
  [r[:metadata]["mixed"], r.data.version_id]
end
