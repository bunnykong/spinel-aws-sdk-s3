require_relative "common"

p = {bucket: "bucket", key: "key"}
%w[valid mismatch].each do |quality|
  name = "checksum-get-" + quality
  observe(name) do
    res = peer_client(name).get_object(p.merge(checksum_mode: "ENABLED"))
    [res.body.read, res.checksum_sha256]
  end
end
%w[CRC32 SHA1 SHA256 CRC32C CRC64NVME SHA512 MD5 XXHASH64 XXHASH3 XXHASH128].each do |algorithm|
  name = "checksum-put-" + algorithm
  observe(name) { peer_client(name).put_object(p.merge(body: "payload", checksum_algorithm: algorithm)).etag }
end
