module Scenarios
  def self.delete_objects(c)
    name = "writes/multi + é"
    obj = c.put_object(bucket: bucket, key: name, body: small)
    r = c.delete_objects(bucket: bucket, delete: {objects: [{key: name, version_id: obj.version_id}], quiet: false})
    check("reported deletion", r.deleted.size == 1 && r.deleted.first.version_id == obj.version_id)
    row("deleted", [status(r), r.deleted.map { |x| [x.key, x.delete_marker, x.delete_marker_version_id] },
                    r.errors.map { |x| [x.key, x.version_id, x.code, x.message] }])
    quiet = c.delete_objects(bucket: bucket, delete: {objects: [{key: name}], quiet: true})
    row("quiet", [status(quiet), quiet.deleted.size, quiet.errors.size])
  end
end
