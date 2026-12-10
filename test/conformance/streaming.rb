require_relative "common"
require "pathname"

p = {bucket: "bucket", key: "object"}
dir = ENV.fetch("S3_CASE_DIR")
observe("get/body") do
  r = peer_client("bytes-body").get_object(p)
  b = r.body
  first = b.read
  b.rewind
  [b.class.name, first, b.read, r.content_length.class.name, r.content_length, r.etag, r.version_id,
   r.last_modified.class.name, r.last_modified.utc.iso8601, r.metadata.sort]
end
observe("get/range") do
  r = peer_client("bytes-range").get_object(p.merge(range: "bytes=2-4"))
  [r.context.http_response.status_code, r.body.read, r.content_length]
end
observe("get/content-range") do
  peer_client("bytes-range-reader").get_object(p.merge(range: "bytes=2-4")).content_range
end
observe("get/gzip") do
  r = peer_client("chunked-content").get_object(p)
  [r.content_length, r.body.read.unpack1("H*")]
end
observe("block/headers") do
  out = +"".b
  types = []
  r = peer_client("bytes-block-head").get_object(p) do |chunk, headers|
    out << chunk
    types << (headers && headers["etag"])
  end
  [out, types.uniq, r.body.class.name]
end
observe("block/strict-lambda") do
  data = +"".b
  callback = ->(chunk, headers) { data << chunk; headers["etag"] }
  peer_client("bytes-lambda").get_object(p, &callback)
  data
end
observe("block/error") do
  peer_client("bytes-block-raise").get_object(p) { |_chunk| raise IOError, "consumer stopped" }
  "success"
end
observe("target/path") do
  path = File.join(dir, "success")
  File.binwrite(path, "old")
  File.chmod(0644, path)
  r = peer_client("bytes-target").get_object(p.merge(response_target: path))
  [File.binread(path), r.body.class.name, (File.stat(path).mode & 0777).to_s(8)]
end
observe("target/path-read") do
  path = File.join(dir, "body-read")
  r = peer_client("bytes-target-read").get_object(p.merge(response_target: path))
  r.body.read
end
observe("target/pathname") do
  path = Pathname.new(File.join(dir, "pathname"))
  r = peer_client("bytes-pathname").get_object(p.merge(response_target: path))
  [path.binread, r.body.class.name]
end
observe("target/stringio") do
  io = StringIO.new("".b)
  r = peer_client("bytes-io").get_object(p.merge(response_target: io))
  [r.body.equal?(io), io.pos, io.string, r.body.read]
end
observe("target/fileio") do
  path = File.join(dir, "io-file")
  File.open(path, "w+b") do |io|
    r = peer_client("bytes-fileio").get_object(p.merge(response_target: io))
    [r.body.equal?(io), io.pos, io.read, File.binread(path)]
  end
end
observe("target/block-and-path") do
  path = File.join(dir, "also-path")
  bytes = +"".b
  r = peer_client("bytes-both").get_object(p.merge(response_target: path)) { |chunk| bytes << chunk }
  [bytes, File.exist?(path) && File.binread(path), r.body.class.name]
end
["denied", "short", "resume"].each do |kind|
  [true, false].each do |exists|
    name = "#{kind}-file-#{exists}"
    path = File.join(dir, name)
    File.binwrite(path, "prior bytes") if exists
    observe(name + "/call") do
      args = p.merge(response_target: path)
      args[:if_match] = '"stable"' if kind == "resume"
      r = peer_client(name, {max_attempts: kind == "resume" ? 2 : 1}).get_object(args)
      [r.context.http_response.status_code, r.content_length, r.body.class.name]
    end
    observe(name + "/disk") { File.exist?(path) ? File.binread(path) : "(absent)" }
  end
  name = kind + "-block"
  bytes = +"".b
  observe(name + "/call") do
    args = kind == "resume" ? p.merge(if_match: '"stable"') : p
    r = peer_client(name, {max_attempts: kind == "resume" ? 2 : 1}).get_object(args) { |chunk| bytes << chunk }
    [r.context.http_response.status_code, r.content_length]
  end
  observe(name + "/delivered") { bytes }
end
observe("short/no-target") { peer_client("short-buffer").get_object(p).body.read }
[true, false].each do |exists|
  label = "short-range-#{exists}"
  path = File.join(dir, label)
  File.binwrite(path, "prior bytes") if exists
  observe(label + "/call") do
    peer_client(label).get_object(p.merge(range: "bytes=0-7", response_target: path)).content_length
  end
  observe(label + "/disk") { File.exist?(path) ? File.binread(path) : "(absent)" }
end
