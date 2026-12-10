# frozen_string_literal: true

module SigningCases
  BUCKET = "willow-archive"
  KEY = "shelf/space + Ω*/object"
  REGION = "eu-west-2"
  ENDPOINT = "http://localhost:9123"
  CLOCK = Time.utc(2020, 6, 4, 11, 12, 13)

  def self.credentials = Aws::Credentials.new("fixture-id", "fixture-secret", "session/+=token")

  def self.operations(c)
    b = BUCKET
    k = KEY
    yield "head_object", c.head_object(bucket: b, key: k, version_id: "v +", part_number: 3,
                                       if_match: '"match"', checksum_mode: "ENABLED")
    yield "get_object", c.get_object(bucket: b, key: k, version_id: "v +", range: "bytes=7-33", if_match: '"match"')
    yield "put_object", c.put_object(bucket: b, key: k, body: "\0\xFF".b, metadata: {"tone" => "deep blue"},
                                     cache_control: "private", content_type: "application/x-clay", if_match: '"match"',
                                     if_none_match: "*", server_side_encryption: "AES256", checksum_sha256: "AQID")
    yield "delete_object", c.delete_object(bucket: b, key: k, version_id: "v +")
    yield "copy_object", c.copy_object(bucket: b, key: k, copy_source: "willow-archive/s%20x?versionId=one",
                                       copy_source_if_match: '"match"', tagging_directive: "REPLACE", tagging: "a=b",
                                       metadata_directive: "REPLACE", content_type: "application/x-clay",
                                       checksum_algorithm: "SHA256", if_match: '"older"')
    yield "list_objects_v2", c.list_objects_v2(bucket: b, prefix: "shelf/ +", continuation_token: "a+/=", max_keys: 4)
  end

  def self.presigns(p)
    opts = {bucket: BUCKET, key: KEY, expires_in: 314, time: CLOCK}
    get = opts.merge(response_content_disposition: 'attachment; filename="m + n"', response_content_type: "image/png", version_id: "v+")
    put = opts.merge(content_type: "application/x-clay", server_side_encryption: "AES256",
                     checksum_sha256: "AQID", metadata: {"tone" => "navy"})
    part = opts.merge(part_number: 9, upload_id: "u /+", checksum_algorithm: "SHA256")
    yield "url/get", p.presigned_url(:get_object, get.dup), {}, nil
    yield "url/put", p.presigned_url(:put_object, put.dup), {}, put[:content_type]
    yield "url/part", p.presigned_url(:upload_part, part.dup), {}, nil
    url, headers = p.presigned_request(:get_object, get)
    yield "request/get", url, headers, nil
    url, headers = p.presigned_request(:put_object, put)
    yield "request/put", url, headers, put[:content_type]
    url, headers = p.presigned_request(:upload_part, part)
    yield "request/part", url, headers, nil
  end
end
