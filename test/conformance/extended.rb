require_relative "common"
require "tempfile"

observe("empty-collections") do
  page = peer_client("list-empty").list_objects_v2(bucket: "bucket")
  list = page.contents
  before = [list.class.name, list.nil?, page.to_h.key?(:contents), page.data.is_a?(Struct)]
  list << Aws::S3::Types::Object.new(key: "plum")
  [before, list.nil?, page.to_h[:contents], page.data["contents"].equal?(list)]
end
observe("response-reflection") do
  head = peer_client("bytes-reflect").head_object(bucket: "bucket", key: "k")
  [head.respond_to?(:etag), head.respond_to?("etag"), head.respond_to?(:upload_id), head.respond_to?(:context), head.respond_to?(:orchard), head.data.members.include?(:content_range)]
end
observe("last-page") do
  response = peer_client("bytes-last").head_object(bucket: "bucket", key: "k")
  begin
    response.next_page
  rescue Aws::PageableResponse::LastPageError => error
    [response.last_page?, !response.next_page?, error.response.equal?(response), response.each_page.to_a.size]
  end
end
observe("version-pages") do
  result = []
  p = peer_client("version-pages").list_object_versions(bucket: "bucket", max_keys: 1)
  p.each_page { |r| result << [r.versions.first.key, r.next_page?] }
  result
end
observe("explicit-encoding") do
  page = peer_client("values-versions-noecho").list_object_versions(bucket: "bucket", encoding_type: "url")
  [page.next_key_marker, page.versions.first.key]
end
observe("struct-input") do
  item = Aws::S3::Types::ObjectIdentifier.new(key: "object", size: "7")
  peer_client("conditional-struct").delete_objects(bucket: "bucket", delete: {objects: [item]}).deleted.first.key
end
presigner = Aws::S3::Presigner.new(client: Aws::S3::Client.new(options))
[{use_accelerate_endpoint: true}, {use_dualstack_endpoint: true},
 {use_accelerate_endpoint: true, use_dualstack_endpoint: true}, {secure: nil},
 {response_target: StringIO.new}].each_with_index do |extra, index|
  observe("presign-options-#{index}") do
    p = {bucket: "orchard", key: "x", time: Time.utc(2025)}.merge(extra)
    presigner.presigned_url(:get_object, p)
  end
end
observe("missing-credentials-sign") do
  c = peer_client("bytes-missing", {credentials: Aws::Credentials.new("", "")})
  c.get_object(bucket: "bucket", key: "k").body.read
end
observe("caller-io") do
  out = Tempfile.new("orchard-", ENV.fetch("S3_CASE_DIR"))
  begin
    r = peer_client("bytes-tempfile").get_object(bucket: "bucket", key: "k", response_target: out)
    [r.body.equal?(out), out.pos, out.read]
  ensure
    out.close!
  end
end
%w[CRC32 CRC32C CRC64NVME SHA1 SHA256].each do |name|
  %w[valid mismatch].each do |kind|
    # The pinned SDK needs the optional aws-crt gem to check the two newer CRCs.
    # Their bad-digest cases are independently asserted by the package suite.
    next if kind == "mismatch" && %w[CRC32C CRC64NVME].include?(name)
    label = "digest-#{name}-#{kind}"
    observe(label) do
      peer_client(label).get_object(bucket: "bucket", key: "object", checksum_mode: "ENABLED").body.read
    end
  end
end

%w[standard legacy adaptive].each do |mode|
  label = "retry-RequestThrottled-400-1-settings-#{mode}"
  observe(label) { peer_client(label, {retry_mode: mode, max_attempts: 2}).get_object(bucket: "bucket", key: "k").body.read }
end
[["unknown", 2], [:standard, 2], ["standard", 0]].each_with_index do |(mode, n), i|
  label = "retry-SlowDown-503-1-settings-#{i}"
  observe(label) { peer_client(label, {retry_mode: mode, max_attempts: n}).get_object(bucket: "bucket", key: "k").body.read }
end
observe("sse-key-on-http") do
  peer_client("bytes-clear").get_object(bucket: "bucket", key: "k", sse_customer_key: "orchard")
end
observe("closed-upload-file") do
  path = File.join(ENV.fetch("S3_CASE_DIR"), "closed-input")
  File.binwrite(path, "orchard")
  file = File.open(path, "rb")
  file.close
  r = peer_client("checksum-put-closed").put_object(bucket: "bucket", key: "k", body: file)
  [r.etag, file.closed?, File.binread(path)]
end
