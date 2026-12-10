module Scenarios
  def self.upload_part(c)
    %w[CRC32 SHA1 SHA256].each do |algorithm|
      name = "writes/part"
      id = c.create_multipart_upload(bucket: bucket, key: name, checksum_algorithm: algorithm).upload_id
      part = c.upload_part(bucket: bucket, key: name, part_number: 1, upload_id: id, body: small, checksum_algorithm: algorithm)
      row("part " + algorithm, [status(part), part.etag, checksums(part)])
      c.abort_multipart_upload(bucket: bucket, key: name, upload_id: id)
    end
  end
end
