require_relative "../conformance/common"

params = {bucket: "bucket", key: "record"}
client = peer_client("bytes-surface")
head = client.head_object(params)
observe("canonical-headers-from-response") do
  h = head.context.http_response.headers
  [h["etag"], h["ETag"], h[:etag], h["Content-Length"]]
end
observe("canonical-headers-in-block") do
  seen = []
  client.get_object(params) { |_, h| seen << [h["ETag"], h[:etag], h["Content-Length"]] }
  seen.uniq
end
observe("saved-header-enumerator") do
  headers = head.context.http_response.headers
  headers.clear
  headers[:Before] = 1
  saved = headers.each_pair
  headers.clear
  headers[:After] = 2
  [saved.to_a, headers.to_h]
end
observe("saved-header-edits") do
  headers = head.context.http_response.headers
  headers.clear
  headers[:First] = 1
  saved = headers.each_pair
  headers[:First] = 2
  headers[:Second] = 3
  [saved.to_a, saved.size]
end
observe("cloned-page-cache") do
  page = peer_client("page-surface").list_objects_v2(bucket: "bucket")
  before = page.next_page?
  page.data.next_continuation_token = nil
  [before, page.next_page?, page.clone.next_page?]
end
observe("response-json") do
  decoded = JSON.parse(head.to_json)
  [decoded.class.name, decoded.is_a?(Hash) && decoded["content_length"]]
end
observe("full-response-json") { JSON.parse(head.to_json) }
observe("struct-json") { JSON.parse(head.data.to_json).is_a?(Hash) }
observe("response-values-at") { head.values_at(head.members.index(:etag), head.members.index(:content_length)) }
observe("response-struct-setter") { head.etag = '"edited"'; head.data.etag }
observe("result-response-callback") do
  seen = []
  r = head.on_success { |result| seen << result.content_length }
  [r.equal?(head), seen]
end
observe("validated-digest-reader") do
  peer_client("surface-checksum").get_object(params.merge(checksum_mode: "ENABLED")).checksum_validated
end
observe("unverified-digest-reader") { client.get_object(params).checksum_validated }
observe("request-context-retries") { head.context.retries }
observe("retried-context") do
  peer_client("retry-SlowDown-503-1", {max_attempts: 2}).get_object(params).context.retries
end
observe("timestamp-nanoseconds") do
  t = peer_client("list-decimals").list_objects_v2(bucket: "bucket").contents.first.last_modified
  [t.utc.iso8601(9), t.nsec]
end
observe("typed-top-get") do
  p = Aws::S3::Types::GetObjectRequest.new(bucket: "bucket", key: "record")
  client.get_object(p).body.read
end
observe("typed-top-head") do
  p = Aws::S3::Types::HeadObjectRequest.new(bucket: "bucket", key: "record")
  client.head_object(p).content_length
end
observe("nested-nil-unknown") do
  peer_client("surface-delete").delete_objects(bucket: "bucket", delete: {objects: [{key: "keep", unused: nil}]}).deleted.size
end
observe("no-attributes-argument") { peer_client("surface-attrs").get_object_attributes(bucket: "bucket", key: "record", object_attributes: []).object_size }
observe("response-pager") { head.pager.class.name }
observe("response-array-of-members") { head.data.values_at(0, 1).size }

class RewindableTarget
  def initialize
    @store = StringIO.new(+"")
  end
  def write(bytes) = @store.write(bytes)
  def rewind = @store.rewind
  def read(*args) = @store.read(*args)
  def size = @store.size
  def contents = @store.string
end
target = RewindableTarget.new
observe("caller-io-without-truncate") do
  r = peer_client("target-can-rewind", {max_attempts: 2}).get_object(params.merge(response_target: target))
  [r.body.equal?(target), r.body.read]
end
observe("caller-io-final-bytes") { target.contents }

["file", "memory"].each do |kind|
  path = File.join(ENV.fetch("S3_CASE_DIR"), "reset")
  io = kind == "file" ? File.open(path, "w+b") : StringIO.new(+"")
  begin
    observe("caller-io-reset-" + kind) do
      r = peer_client("target-reset-" + kind, {max_attempts: 2}).get_object(params.merge(response_target: io))
      [r.body.equal?(io), io.read, r.context.retries]
    end
  ensure
    io.close
  end
end

%w[redirect-loc-relative redirect-loc-absolute].each do |label|
  observe(label) { peer_client(label).get_object(params).body.read }
end
observe("redirect-body-same") { peer_client("redirect-body-same", {http_read_timeout: 0.5}).put_object(params.merge(body: "sample")).etag }

observe("managed-range-path") do
  file = File.join(ENV.fetch("S3_CASE_DIR"), "range-body")
  r = client.get_object(params.merge(response_target: file, range: "bytes=0-2"))
  [r.body.closed?, File.basename(r.body.path), File.binread(file)]
end
