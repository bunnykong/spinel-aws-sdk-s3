module Scenarios
  def self.get_object(c)
    params = {bucket: bucket, key: key, version_id: version, if_match: etag}
    r = c.get_object(params)
    row("get", [fields(r), OpenSSL::Digest::SHA256.hexdigest(r.body.read)])
    chunks = "".b
    ranged = c.get_object(bucket: bucket, key: key, range: "bytes=1-254") { |chunk| chunks << chunk }
    row("range", [fields(ranged), OpenSSL::Digest::SHA256.hexdigest(chunks)])
    dest = File.join(ENV.fetch("S3_DIR"), "download.bin")
    target = c.get_object(bucket: bucket, key: "fixtures/twenty", response_target: dest)
    row("file", [status(target), File.size(dest), OpenSSL::Digest::SHA256.file(dest).hexdigest])
    target.body.close
    failure("NoSuchKey") { c.get_object(bucket: bucket, key: "absent") }
    failure("NoSuchVersion") { c.get_object(bucket: bucket, key: key, version_id: "10000000-0000-0000-0000-000000000000") }
    failure("InvalidRange") { c.get_object(bucket: bucket, key: key, range: "bytes=123456789-") }
    failure("PreconditionFailed") { c.get_object(bucket: bucket, key: key, if_match: '"other"') }
  end
end
