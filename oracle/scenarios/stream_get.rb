module Scenarios
  def self.stream_get(c)
    digest = OpenSSL::Digest.new("SHA256")
    size = 0
    chunks = 0
    r = c.get_object(bucket: bucket, key: "fixtures/stream") do |part|
      digest.update(part)
      size += part.bytesize
      chunks += 1
    end
    check("stream delivered in chunks", chunks > 1)
    check("all bytes delivered", size == 200 * 1024 * 1024 && size == r.content_length)
    check("stream digest", digest.hexdigest == ENV.fetch("S3_STREAM_SHA"))
    row("stream", [status(r), size, digest.hexdigest])
  end
end
