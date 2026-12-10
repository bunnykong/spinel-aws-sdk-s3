module Scenarios
  def self.list_object_versions(c)
    page = c.list_object_versions(bucket: bucket, prefix: "history/", max_keys: 1)
    pages = 0
    seen = 0
    loop do
      versions = page.versions.map do |v|
        [v.key, v.version_id, v.is_latest, v.etag, v.size, v.last_modified.utc.iso8601(9), v.storage_class,
         v.owner&.id, v.owner&.display_name, v.checksum_algorithm, v.checksum_type]
      end
      markers = page.delete_markers.map { |m| [m.key, m.version_id, m.is_latest, m.last_modified.utc.iso8601(9), m.owner&.id, m.owner&.display_name] }
      seen += versions.size + markers.size
      # MinIO embeds a fresh listing-cache UUID in its opaque cursor. Feed it
      # back unchanged and compare its key and the exact returned version ID.
      marker = page.next_key_marker&.gsub(/id:[a-f0-9-]{36}/, "id:<cache>")
      row("versions", [status(page), page.is_truncated, marker, page.next_version_id_marker, versions, markers])
      pages += 1
      break unless page.is_truncated
      check("version pagination advances", pages < 6)
      page = c.list_object_versions(bucket: bucket, prefix: "history/", max_keys: 1, key_marker: page.next_key_marker,
                                    version_id_marker: page.next_version_id_marker)
    end
    check("all versions and marker visited", seen == 4)
  end
end
