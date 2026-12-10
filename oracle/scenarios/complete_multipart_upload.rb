module Scenarios
  def self.complete_multipart_upload(c)
    name = "writes/complete"
    old = c.put_object(bucket: bucket, key: name, body: "older")
    id = c.create_multipart_upload(bucket: bucket, key: name, checksum_algorithm: "SHA256",
                                   checksum_type: "COMPOSITE").upload_id
    first = small * 5120
    a = c.upload_part(bucket: bucket, key: name, upload_id: id, part_number: 1, body: first, checksum_algorithm: "SHA256")
    b = c.upload_part(bucket: bucket, key: name, upload_id: id, part_number: 2, body: small, checksum_algorithm: "SHA256")
    parts = [{part_number: 1, etag: a.etag, checksum_sha256: a.checksum_sha256},
             {part_number: 2, etag: b.etag, checksum_sha256: b.checksum_sha256}]
    r = c.complete_multipart_upload(bucket: bucket, key: name, upload_id: id, multipart_upload: {parts: parts},
                                    mpu_object_size: first.bytesize + small.bytesize, if_match: old.etag, checksum_type: "COMPOSITE")
    data = c.get_object(bucket: bucket, key: name, version_id: r.version_id).body.read
    check("multipart content", OpenSSL::Digest::SHA256.hexdigest(data) == OpenSSL::Digest::SHA256.hexdigest(first + small))
    row("complete", [status(r), r.etag, r.location, checksums(r), r.checksum_type, OpenSSL::Digest::SHA256.hexdigest(data)])
  end
end
