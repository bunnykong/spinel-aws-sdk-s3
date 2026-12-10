# frozen_string_literal: true

module SigningCases
  BUCKET = "willow-archive"
  KEY = "shelf/space + Ω*/object"
  REGION = "eu-west-2"
  ENDPOINT = "http://localhost:9123"
  CLOCK = Time.utc(2020, 6, 4, 11, 12, 13)
  REDIRECT_QUERY = "flag&value=a+b&other=a%2Bb&dup=k=z&dup=k=a&escape=%2f&repeat=b&repeat=a"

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
    yield "delete_objects", c.delete_objects(bucket: b, delete: {objects: [{key: "s<é&", version_id: "v+"},
                                                                          {key: "others/one"}], quiet: false})
    yield "list_object_versions", c.list_object_versions(bucket: b, prefix: "ver/ +", max_keys: 2,
                                                         key_marker: "prev +", version_id_marker: "id /")
    yield "create_multipart_upload", c.create_multipart_upload(bucket: b, key: k, content_type: "application/x-clay",
                                                               checksum_algorithm: "SHA256", checksum_type: "COMPOSITE")
    yield "upload_part", c.upload_part(bucket: b, key: k, part_number: 2, upload_id: "up +", body: "part", checksum_algorithm: "SHA256")
    yield "upload_part_copy", c.upload_part_copy(bucket: b, key: k, upload_id: "up +", part_number: 2,
                                                 copy_source: "willow-archive/source%20text?versionId=old",
                                                 copy_source_range: "bytes=1-300", copy_source_if_match: '"match"')
    yield "complete_multipart_upload", c.complete_multipart_upload(bucket: b, key: k, upload_id: "up +",
                                  multipart_upload: {parts: [{part_number: 1, etag: '"object"', checksum_sha256: "AQID"}]},
                                  checksum_type: "COMPOSITE", mpu_object_size: 15, if_match: '"match"')
    yield "abort_multipart_upload", c.abort_multipart_upload(bucket: b, key: k, upload_id: "up +")
    yield "put_object_tagging", c.put_object_tagging(bucket: b, key: k, tagging: {tag_set: [{key: "xml", value: "a < b & c\r\nz"}]})
    yield "get_object_tagging", c.get_object_tagging(bucket: b, key: k, version_id: "v+")
    yield "get_object_attributes", c.get_object_attributes(bucket: b, key: k, object_attributes: %w[ETag ObjectParts Checksum ObjectSize])
  end

  def self.presigns(p)
    opts = {bucket: BUCKET, key: KEY, expires_in: 314, time: CLOCK}
    get = opts.merge(response_content_disposition: 'attachment; filename="m + n"', response_content_type: "image/png", version_id: "v+")
    put = opts.merge(content_type: "application/x-clay", server_side_encryption: "AES256",
                     checksum_sha256: "AQID", metadata: {"tone" => "navy"})
    part = opts.merge(part_number: 9, upload_id: "u /+", checksum_algorithm: "SHA256", checksum_sha256: "AQID")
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
