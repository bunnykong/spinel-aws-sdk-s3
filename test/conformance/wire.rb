require_relative "common"

# The on-wire path, headers and serialized request bodies are in the parallel -wire.jsonl files.
p = {bucket: "bucket", key: "object"}
keys = [" a+b%/t~=/Ω", "/leading", "double//slash", "trailing/", "%2B", "dir/./b/../c"]
keys.each_with_index do |key, i|
  name = "bytes-key-#{i}"
  observe(name) { peer_client(name).get_object(p.merge(key: key)).body.read }
end
["bucket/src%20%2B%25%3D%C3%A9?versionId=one%2Btwo%2F%3D", "bucket/a+b%20c?versionId=v+1",
 "bucket/a b+%/~=é//k?versionId=v/+=", "/bucket//k?versionId=null"].each_with_index do |source, i|
  %w[whole part].each do |op|
    name = "copy-#{op}-#{i}"
    observe(name) do
      c = peer_client(name)
      if op == "whole"
        c.copy_object(p.merge(copy_source: source)).copy_object_result.etag
      else
        c.upload_part_copy(p.merge(copy_source: source, copy_source_range: "bytes=0-2",
                                   upload_id: "up+/=", part_number: 2)).copy_part_result.etag
      end
    end
  end
end
[true, false].each do |quiet|
  name = "quiet-#{quiet}"
  observe(name) do
    r = peer_client(name).delete_objects(bucket: "bucket", delete: {objects: [{key: "a", version_id: "null"}, {key: "b"}], quiet: quiet})
    [r.deleted.map { |d| [d.key, d.version_id] }, r.errors.map { |e| [e.key, e.code] }]
  end
end
observe("conditional-delete") do
  r = peer_client("conditional-delete").delete_objects(bucket: "bucket", delete: {objects: [
    {key: "object", etag: '"before"', size: 7, last_modified_time: Time.utc(2025, 3, 4, 5, 6, 7)}
  ]})
  r.deleted.map(&:key)
end
observe("typo-delete") do
  peer_client("conditional-typo").delete_objects(bucket: "bucket", delete: {objects: [{key: "object", versoin_id: "v1"}]})
  "sent"
end
observe("list-empty") do
  r = peer_client("list-empty").list_objects_v2(bucket: "bucket")
  [r.contents, r.is_truncated, r.next_continuation_token]
end
observe("versions-empty") do
  r = peer_client("list-versions-empty").list_object_versions(bucket: "bucket")
  [r.versions, r.delete_markers, r.is_truncated, r.next_key_marker, r.next_version_id_marker]
end
observe("list-each-page") do
  found = []
  peer_client("page-list").list_objects_v2(bucket: "bucket").each_page { |page| found << page.contents.first.key }
  found
end
observe("list-next-page") do
  page = peer_client("page-next").list_objects_v2(bucket: "bucket")
  [page.next_page?, page.next_page.contents.first.key]
end
observe("list-each") do
  pages = []
  peer_client("page-enum").list_objects_v2(bucket: "bucket").each { |page| pages << page.contents.first.key }
  pages
end
observe("response/index") { peer_client("bytes-index").head_object(p)[:content_length] }
observe("response/to_h") { peer_client("bytes-hash").head_object(p).to_h[:content_length] }
observe("response/request-id") do
  peer_client("bytes-requestid").head_object(p).context.http_response.headers["x-amz-request-id"]
end
observe("response/credentials") do
  c = peer_client("bytes-creds", {credentials: Aws::Credentials.new("object-id", "object-secret", "object-session")})
  c.head_object(p).content_length
end
# The previous HEAD uses an explicit credentials object alongside static keywords.
# The request signature is reduced to the selected synthetic ID by the peer.
observe("error/rescue-parent") do
  begin
    peer_client("xml-NoSuchKey-404").get_object(p)
  rescue Aws::Errors::ServiceError => e
    [e.class.name, e.code]
  end
end
observe("error/rescue-named") do
  begin
    peer_client("xml-InvalidObjectState-403").get_object(p)
  rescue Aws::S3::Errors::InvalidObjectState => e
    e.code
  end
end
