module Scenarios
  def self.delete_object(c)
    newer = c.put_object(bucket: bucket, key: "writes/delete", body: "delete this version")
    r = c.delete_object(bucket: bucket, key: "writes/delete", version_id: newer.version_id)
    check("deleted requested version", r.version_id == newer.version_id)
    row("delete", [status(r)])
    failure("NoSuchVersion") { c.get_object(bucket: bucket, key: "writes/delete", version_id: newer.version_id) }
  end
end
