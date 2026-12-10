module Scenarios
  def self.presigned_url(c)
    signer = Aws::S3::Presigner.new(client: c)
    url = signer.presigned_url(:get_object, bucket: bucket, key: key, version_id: version, expires_in: 180,
                               response_content_disposition: "attachment; filename=\"river.bin\"",
                               response_content_type: "application/x-quartz")
    got = fetch_signed(url, "GET", {}, "")
    row("presigned get", [got.code, got["content-disposition"], got["content-type"], OpenSSL::Digest::SHA256.hexdigest(got.body)])
    url = signer.presigned_url(:put_object, bucket: bucket, key: "writes/presigned", expires_in: 180)
    put = fetch_signed(url, "PUT", {}, small)
    row("presigned put", [put.code, put["etag"], c.head_object(bucket: bucket, key: "writes/presigned").content_length])
    url = signer.presigned_url(:upload_part, bucket: bucket, key: "writes/presigned-parts", part_number: 1,
                               upload_id: ENV.fetch("S3_PRESIGN_UPLOAD"), checksum_algorithm: "SHA256", expires_in: 180)
    part = fetch_signed(url, "PUT", {}, small)
    row("presigned part", [part.code, part["etag"]])
  end
end
