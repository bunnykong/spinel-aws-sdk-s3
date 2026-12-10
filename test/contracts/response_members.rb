require_relative "../conformance/common"
params = {bucket: "bucket", key: "record"}
head = peer_client("bytes-head").head_object(params)
page = peer_client("page-surface").list_objects_v2(bucket: "bucket")
other = peer_client("bytes-repeat").head_object(params)
observe("reflection-before-and-after") do
  [head.respond_to?(:etag), head.respond_to?(:etag=), head.respond_to?(:contents), page.respond_to?(:contents),
   page.respond_to?(:etag), other.respond_to?(:contents=), head.data.respond_to?(:etag=)]
end
observe("per-instance-setters") do
  head.etag = '"front"'
  other.data.etag = '"back"'
  page.contents.first.key = "edited"
  [head.data.etag, other.etag, page.contents.first.key]
end
observe("wrong-response-method") { page.etag }
observe("copies") { [head.dup.etag, head.dup.respond_to?(:contents)] }
observe("clones") { head.clone.etag }
observe("values-at-ranges") { head.values_at(0..2, -1).map { |v| v.nil? ? nil : v.class.name } }
observe("checksum-checked-name") { peer_client("limits-digest-crc32c-good").get_object(params.merge(checksum_mode: "ENABLED")).checksum_validated }
observe("checksum-checked-crc64") { peer_client("limits-digest-crc64-good").get_object(params.merge(checksum_mode: "ENABLED")).checksum_validated }
observe("struct-json") { JSON.parse(head.data.to_json).class.name }
observe("nested-json") { JSON.parse(page.to_json)["contents"].first["key"] }
observe("struct-through-json") { JSON.parse(JSON.generate([head.data])).first.class.name }
observe("nonmember-read") { head[:contents] }
observe("on-success-return") { head.on_success { :ignored }.equal?(head) }
observe("context-first") { [head.context.operation_name, head.context.retries] }
observe("ordinary-path") do
  path = File.join(ENV.fetch("S3_CASE_DIR"), "ordinary")
  b = peer_client("bytes-path").get_object(params.merge(response_target: path)).body
  [b.respond_to?(:path), b.respond_to?(:closed?), b.open?]
end
observe("range-path") do
  path = File.join(ENV.fetch("S3_CASE_DIR"), "ranged")
  b = peer_client("bytes-range").get_object(params.merge(response_target: path,range:"bytes=0-2")).body
  [File.basename(b.path),b.closed?,b.respond_to?(:open?)]
end
h = head.context.http_response.headers
observe("header-normal") do
  h["X-Shade"] = "blue"
  h.update({"X-Width"=>"3"})
  [h.key?(:'x-shade'),h.has_key?("X-SHADE"),h.include?(:"X-Width"),h.values_at(:"X-sHadE","X-WIDTH"),h.delete(:"x-width")]
end
observe("header-coercion") do
  h["X-Shade"] = 7
  h.update("X-Blank"=>nil, "X-Flag"=>false)
  [h[:'x-shade'],h["X-blank"],h["x-FLAG"],h.to_hash["x-shade"],h.values_at("x-blank")]
end
observe("callback-header-coercion") do
  out = []
  peer_client("bytes-callback").get_object(params) do |_,headers|
    headers["X-Local"] = 5
    out << headers[:'x-local']
  end
  out.uniq
end
observe("count-block") { [head.count,head.count { |v| !v.nil? }] }
observe("count-argument") { head.count(nil) }
observe("page-cache-after-change") do
  before = page.next_page?
  page.data.is_truncated = false
  [before,page.next_page?]
end
observe("key-assignment") do
  head[:etag] = '"set"'
  head.data.etag
end
%w[envelope-default-ns envelope-prefixed envelope-empty-message envelope-wrapped-200].each do |name|
  observe(name) do
    begin
      r = peer_client(name).put_object(params.merge(body: "x"))
      ["ok",r.context.http_response.status_code]
    rescue Aws::Errors::ServiceError => e
      [e.class.name,e.code,e.message,e.is_a?(Aws::S3::Errors::InvalidObjectState) ? e.storage_class : nil]
    end
  end
end
class OrchardIdentifier < Aws::S3::Types::ObjectIdentifier; end
observe("typed-subclass") do
  nested = Aws::S3::Types::Delete.new(objects: [OrchardIdentifier.new(key:"leaf")])
  peer_client("typed-batch").delete_objects(bucket:"bucket",delete:nested).deleted.first.key
end
%w[envelope-default-ns envelope-prefixed envelope-empty-message].each do |name|
  observe(name + "-GET") do
    begin
      peer_client(name).get_object(params)
      "success"
    rescue Aws::Errors::ServiceError => e
      [e.class.name,e.code,e.message,e.is_a?(Aws::S3::Errors::InvalidObjectState) ? e.storage_class : nil]
    end
  end
end
observe("typed-top-context") do
  input = Aws::S3::Types::HeadObjectRequest.new(bucket:"bucket",key:"leaf")
  data = peer_client("bytes-typed").head_object(input).context.params
  [data.class.name,data[:key]]
end
observe("typed-nil-member") do
  nested = Aws::S3::Types::Delete.new(objects: [nil,Aws::S3::Types::ObjectIdentifier.new(key:"leaf")])
  peer_client("typed-batch").delete_objects(bucket:"bucket",delete:nested).deleted.first.key
end

item = Aws::S3::Types::Object.new(key: "leaf", size: 8, last_modified: Time.utc(2025))
list = Aws::S3::Types::ListObjectsV2Output.new(contents: [item], is_truncated: false)
record = Aws::S3::Types::HeadObjectOutput.new(etag: '"one"', metadata: {"tint"=>"blue"}, ssekms_key_id: "example")
observe("standalone-fields") { JSON.parse(record.to_json) }
observe("standalone-nested") { JSON.parse(JSON.generate([list])).first }
observe("nonmember-data") { record[:contents] }
observe("nonmember-data-write") { record[:contents] = nil }
observe("integer-data") { [record[0],record[-1]] }

observe("typed-checksum-context") do
  input = Aws::S3::Types::PutObjectRequest.new(bucket: "bucket", key: "leaf", body: "fruit")
  context = peer_client("upload-typed", {request_checksum_calculation: "when_supported"}).put_object(input).context
  [context.params.equal?(input), input.checksum_algorithm]
end
observe("unknown-data-member") { head.data[:contents] }
observe("unknown-response-setter") { head[:contents] = [] }
observe("named-and-indexed-member") do
  index = head.members.index(:etag)
  head[index] = '"indexed"'
  [head["etag"],head.data[index]]
end

observe("copy-field-independence") do
  head.etag = '"original"'
  duplicate = head.dup
  cloned = head.clone
  duplicate.etag = '"duplicate"'
  cloned.etag = '"clone"'
  [head.etag, duplicate.etag, cloned.etag, duplicate.context.equal?(head.context), cloned.context.equal?(head.context)]
end

# Even when the compiler mistakes a later indexed assignment for a Hash
# operation, an implicit count must never request another page or call the block.
observe("count-block-no-page-fetch") do
  count_page = peer_client("page-surface").list_objects_v2(bucket: "bucket")
  total = count_page.count { raise "count called the user's block" }
  count_page[:is_truncated] = false
  total
end
observe("explicit-page-enumerator") do
  page.data.is_truncated = false
  head.each.to_a.map { |entry| entry.etag }
end
