module Scenarios
  def self.presigned_request(c)
    signer = Aws::S3::Presigner.new(client: c)
    url, headers = signer.presigned_request(:get_object, bucket: bucket, key: key, version_id: version, expires_in: 180)
    got = fetch_signed(url, "GET", headers, "")
    row("request get", [got.code, headers, OpenSSL::Digest::SHA256.hexdigest(got.body)])
    url, headers = signer.presigned_request(:put_object, bucket: bucket, key: "writes/presigned", expires_in: 180)
    put = fetch_signed(url, "PUT", headers, small)
    row("request put", [put.code, headers, put["etag"]])
    url, headers = signer.presigned_request(:upload_part, bucket: bucket, key: "writes/presigned-parts", part_number: 1,
                                           upload_id: ENV.fetch("S3_PRESIGN_UPLOAD"), checksum_algorithm: "SHA256", expires_in: 180)
    part = fetch_signed(url, "PUT", headers, small)
    row("request part", [part.code, headers, part["etag"]])
  end
end
