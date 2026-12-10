require_relative "../conformance/common"
params = {bucket: "bucket", key: "record"}
path = File.join(ENV.fetch("S3_CASE_DIR"), "descriptor")
flags = File::RDWR | File::CREAT | File::TRUNC
io = IO.for_fd(IO.sysopen(path, flags, 0o600))
begin
  observe("descriptor-target-capability") { io.respond_to?(:truncate) }
  observe("descriptor-target-call") do
    r = peer_client("target-can-rewind-file", {max_attempts: 2}).get_object(params.merge(response_target: io))
    r.body.read
  end
ensure
  io.close
end
observe("descriptor-target-disk") { File.binread(path) }
