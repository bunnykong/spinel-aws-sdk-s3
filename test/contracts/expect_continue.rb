require_relative "../conformance/common"
p = {bucket: "bucket", key: "record", if_none_match: "*"}
path = File.join(ENV.fetch("S3_CASE_DIR"), "six.txt")
File.binwrite(path, "sample")
File.open(path, "rb") do |io|
  observe("precondition-answer") { peer_client("precondition-file").put_object(p.merge(body: io)).etag }
  observe("precondition-cursor") { [io.pos, io.read] }
end
