module Scenarios
  def self.abort_multipart_upload(c)
    name = "writes/abort"
    id = c.create_multipart_upload(bucket: bucket, key: name).upload_id
    row("abort", [status(c.abort_multipart_upload(bucket: bucket, key: name, upload_id: id))])
    row("already aborted", [status(c.abort_multipart_upload(bucket: bucket, key: name, upload_id: id))])
    failure("NoSuchUpload") { c.abort_multipart_upload(bucket: bucket, key: name, upload_id: id + "x") }
  end
end
