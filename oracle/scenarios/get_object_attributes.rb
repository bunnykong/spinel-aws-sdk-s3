module Scenarios
  def self.get_object_attributes(c)
    [key, "fixtures/multipart"].each do |name|
      %w[ETag Checksum StorageClass ObjectParts ObjectSize].each do |attribute|
        r = c.get_object_attributes(bucket: bucket, key: name, object_attributes: [attribute])
        info = r.object_parts
        parts = info && [info.total_parts_count, info.part_number_marker, info.next_part_number_marker, info.max_parts,
                         info.is_truncated, info.parts.map { |p| [p.part_number, p.size, checksums(p)] }]
        row("attributes", [status(r), r.etag, r.object_size, r.storage_class, r.checksum && checksums(r.checksum),
                           r.checksum&.checksum_type, parts, r.version_id, r.last_modified&.utc&.iso8601(9), r.delete_marker])
      end
    end
    failure("InvalidArgument") do
      c.get_object_attributes(bucket: bucket, key: key, object_attributes: %w[ETag ObjectSize])
    end
    limited = c.get_object_attributes(bucket: bucket, key: key, version_id: version, object_attributes: ["ObjectSize"])
    row("selection", [limited.object_size, limited.etag, limited.checksum, limited.object_parts, limited.storage_class])
  end
end
