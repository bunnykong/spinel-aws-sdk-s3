require_relative "common"

dir = ENV.fetch("S3_CASE_DIR")
path = File.join(dir, "source")
File.binwrite(path, "sample")
p = {bucket: "bucket", key: "object"}
%w[file stringio].each do |kind|
  %w[put part].each do |op|
    name = "single-#{kind}-#{op}"
    observe(name) do
      f = kind == "file" ? File.open(path, "rb") : StringIO.new("sample")
      c = peer_client("checksum-put-" + name)
      r = if op == "put"
            c.put_object(p.merge(body: f))
          else
            c.upload_part(p.merge(upload_id: "u", part_number: 1, body: f))
          end
      pos = f.pos
      rest = f.read
      f.close
      [r.etag, pos, rest]
    end
  end
end
