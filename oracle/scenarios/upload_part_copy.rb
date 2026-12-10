module Scenarios
  def self.upload_part_copy(c)
    name = "writes/part-copy"
    id = c.create_multipart_upload(bucket: bucket, key: name).upload_id
    r = c.upload_part_copy(bucket: bucket, key: name, upload_id: id, part_number: 1, copy_source: source,
                           copy_source_range: "bytes=4-299", copy_source_if_match: etag)
    part = r.copy_part_result
    xml_time(r, part.last_modified)
    row("part copy", [status(r), part.etag, checksums(part)])
    failure("PreconditionFailed") do
      c.upload_part_copy(bucket: bucket, key: name, upload_id: id, part_number: 1, copy_source: source, copy_source_if_match: '"wrong"')
    end
    c.abort_multipart_upload(bucket: bucket, key: name, upload_id: id)
  end
end
