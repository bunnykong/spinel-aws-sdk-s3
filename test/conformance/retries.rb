require_relative "common"
p = {bucket: "bucket", key: "object"}
[
  ["standard", 1, 2, 503, "SlowDown"], ["standard", 2, 2, 503, "SlowDown"],
  ["standard", 3, 2, 503, "SlowDown"], ["standard", 2, 1, 500, "InternalError"],
  ["standard", 2, 1, 404, "NoSuchKey"], ["standard", 2, 1, 403, "AccessDenied"],
  ["standard", 2, 1, 409, "ConditionalRequestConflict"], ["standard", 2, 1, 412, "PreconditionFailed"],
  ["standard", 2, 1, 429, "Throttling"], ["standard", 2, 1, 400, "SlowDown"],
  ["standard", 2, 1, 400, "BadDigest"], ["standard", 2, 1, 400, "RequestTimeout"],
  ["standard", 2, 1, 400, "RequestTimeoutException"], ["standard", 2, 1, 400, "RequestThrottled"],
  ["standard", 2, 1, 400, "TooManyRequestsException"], ["standard", 2, 1, 503, "ServiceUnavailable"],
  ["legacy", 1, 1, 503, "SlowDown"], ["legacy", 2, 2, 500, "InternalError"],
  ["adaptive", 2, 1, 500, "InternalError"], ["default", nil, 3, 503, "SlowDown"]
].each do |mode, attempts, fails, status, code|
  name = "retry-#{code}-#{status}-#{fails}-#{mode}-#{attempts}"
  url = ENV.fetch("S3_CASE_ENDPOINT") + "/" + name
  cfg = options.merge(endpoint: url, force_path_style: true)
  cfg.delete(:retry_mode) if mode == "default"
  cfg.delete(:max_attempts) if attempts.nil?
  cfg[:max_attempts] = attempts if attempts
  cfg[:retry_mode] = mode unless mode == "default"
  observe(name) { Aws::S3::Client.new(cfg).get_object(p).body.read }
end
bytes = (0..255).to_a.pack("C*") * 8192
path = File.join(ENV.fetch("S3_CASE_DIR"), "replay")
File.binwrite(path, bytes)
["file", "stringio"].each do |type|
  %w[put part].each do |op|
    name = "replay-#{type}-#{op}"
    client = peer_client(name, {max_attempts: 2})
    io = type == "file" ? File.open(path, "rb") : StringIO.new(bytes)
    observe(name) do
      r = if op == "put"
            client.put_object(p.merge(body: io))
          else
            client.upload_part(p.merge(upload_id: "u", part_number: 1, body: io))
          end
      [r.etag, io.pos, bytes.bytesize, OpenSSL::Digest::SHA256.hexdigest(bytes)]
    end
    io.close
  end
end
