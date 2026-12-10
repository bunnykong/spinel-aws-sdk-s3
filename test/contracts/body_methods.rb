require_relative "../conformance/common"
p = {bucket:"orchard",key:"note"}
client = peer_client("bytes-contract")
[false,true].each do |ranged|
  args = p.dup
  args[:range] = "bytes=1-2" if ranged
  label = ranged ? "ranged" : "ordinary"
  observe("callback-body-" + label) do
    segments = []
    b = client.get_object(args) { |text, _| segments << text.bytesize; :accepted }.body
    before = b.size
    result = b.write("OK")
    [before,result,b.size,segments,b.read,b.respond_to?(:rewind),b.respond_to?(:truncate)]
  end
  observe("managed-path-" + label) do
    path = File.join(ENV.fetch("S3_CASE_DIR"),label)
    b = client.get_object(args.merge(response_target: path)).body
    File.basename(b.path)
  end
end
observe("header-enumeration-mutation") do
  h = client.head_object(p).context.http_response.headers
  h.clear
  h[:"SAGE"] = "new"
  arr = []
  value = h.each_pair { |name, v| arr << [name,v] }
  snapshot = h.to_h
  snapshot["sage"] = "other"
  [arr,value,h.keys,h.values,h["Sage"],h.each.to_a]
end
observe("callback-size-during-write") do
  body = nil
  seen = []
  body = client.get_object(p) do |chunk, _|
    seen << body.size if body
    raise ArgumentError if chunk == "stop"
    :accepted
  end.body
  before = body.size
  result = body.write("ok")
  begin
    body.write("stop")
  rescue ArgumentError
  end
  [before, result, seen, body.size]
end
