require_relative "../conformance/common"
require_relative "../support/upload_stream"
p = {bucket: "bucket", key: "record", if_none_match: "*"}
path = File.join(ENV.fetch("S3_CASE_DIR"), "six.txt")
File.binwrite(path, "sample")
File.open(path, "rb") do |io|
  observe("precondition-answer") { peer_client("precondition-file").put_object(p.merge(body: io)).etag }
  observe("precondition-cursor") { [io.pos, io.read] }
end

adapter = SizedOrchardReader.new
adapter.read(2)
observe("precondition-adapter") do
  peer_client("precondition-adapter", request_checksum_calculation: "when_supported").put_object(p.merge(body: adapter)).etag
end
observe("precondition-adapter-remaining") { adapter.read }
