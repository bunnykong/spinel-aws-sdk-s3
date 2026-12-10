require_relative "common"
p = {bucket: "bucket", key: "object"}
[
  ["get-missing-key", :get, {bucket: "bucket"}],
  ["get-missing-bucket", :get, {key: "k"}],
  ["get-nil-key", :get, p.merge(key: nil)],
  ["get-number-key", :get, p.merge(key: 123)],
  ["get-empty-key", :get, p.merge(key: "")],
  ["get-invalid-bucket", :get, p.merge(bucket: "bucket/path")],
  ["get-unknown", :get, p.merge(bogus: "v")],
  ["get-number-range", :get, p.merge(range: 5)],
  ["list-string-count", :list, {bucket: "bucket", max_keys: "1"}],
  ["copy-nil-source", :copy, p.merge(copy_source: nil)],
  ["copy-missing-source", :copy, p],
  ["copy-absent-input", :part, p.merge(upload_id: "u", part_number: 1)],
  ["part-nil-id", :part, p.merge(upload_id: nil, part_number: 1, copy_source: "bucket/source")],
  ["part-string-part", :part, p.merge(upload_id: "u", part_number: "1", copy_source: "bucket/source")],
  ["complete-no-parts", :complete, p.merge(upload_id: "u")],
  ["batch-no-objects", :delete, {bucket: "bucket", delete: {}}],
  ["batch-extra-fields", :delete, {bucket: "bucket", delete: {objects: [{key: "one"}], extra: 1}}],
  ["tags-absent-value", :tag, p.merge(tagging: {tag_set: [{key: "x"}]})],
  ["tag-extra", :tag, p.merge(tagging: {tag_set: [{key: "x", value: "v", extra: "v"}]})]
].each do |name, op, params|
  observe(name) do
    c = peer_client("validate-" + name)
    r = case op
        when :get then c.get_object(params)
        when :list then c.list_objects_v2(params)
        when :copy then c.copy_object(params)
        when :part then c.upload_part_copy(params)
        when :complete then c.complete_multipart_upload(params)
        when :delete then c.delete_objects(params)
        when :tag then c.put_object_tagging(params)
        end
    r.context.http_response.status_code
  end
end
