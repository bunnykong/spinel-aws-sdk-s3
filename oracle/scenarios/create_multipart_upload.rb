module Scenarios
  def self.create_multipart_upload(c)
    r = c.create_multipart_upload(bucket: bucket, key: "writes/new-upload", content_type: "application/x-quartz",
                                  checksum_algorithm: "SHA256", checksum_type: "COMPOSITE")
    check("server assigned upload id", !r.upload_id.to_s.empty?)
    stopped = c.abort_multipart_upload(bucket: bucket, key: "writes/new-upload", upload_id: r.upload_id)
    row("create", [status(r), status(stopped)])
  end
end
