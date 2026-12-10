require_relative "common"
def typed(v)
  case v
  when Time then [v.class.name, v.utc.iso8601(9)]
  when Hash then [v.class.name, v.sort]
  else [v.class.name, v]
  end
end


c = peer_client("surface-head_object")
r = c.head_object({:bucket => "bucket", :key => "object"})
observe("head_object/response") { r.class.name }
observe("head_object/data") { r.data.class.name }
observe("head_object/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("head_object.delete_marker") { typed(r.delete_marker) }
observe("head_object.accept_ranges") { typed(r.accept_ranges) }
observe("head_object.expiration") { typed(r.expiration) }
observe("head_object.restore") { typed(r.restore) }
observe("head_object.archive_status") { typed(r.archive_status) }
observe("head_object.last_modified") { typed(r.last_modified) }
observe("head_object.content_length") { typed(r.content_length) }
observe("head_object.checksum_crc32") { typed(r.checksum_crc32) }
observe("head_object.checksum_crc32c") { typed(r.checksum_crc32c) }
observe("head_object.checksum_crc64nvme") { typed(r.checksum_crc64nvme) }
observe("head_object.checksum_sha1") { typed(r.checksum_sha1) }
observe("head_object.checksum_sha256") { typed(r.checksum_sha256) }
observe("head_object.checksum_sha512") { typed(r.checksum_sha512) }
observe("head_object.checksum_md5") { typed(r.checksum_md5) }
observe("head_object.checksum_xxhash64") { typed(r.checksum_xxhash64) }
observe("head_object.checksum_xxhash3") { typed(r.checksum_xxhash3) }
observe("head_object.checksum_xxhash128") { typed(r.checksum_xxhash128) }
observe("head_object.checksum_type") { typed(r.checksum_type) }
observe("head_object.etag") { typed(r.etag) }
observe("head_object.missing_meta") { typed(r.missing_meta) }
observe("head_object.version_id") { typed(r.version_id) }
observe("head_object.cache_control") { typed(r.cache_control) }
observe("head_object.content_disposition") { typed(r.content_disposition) }
observe("head_object.content_encoding") { typed(r.content_encoding) }
observe("head_object.content_language") { typed(r.content_language) }
observe("head_object.content_type") { typed(r.content_type) }
observe("head_object.content_range") { typed(r.content_range) }
observe("head_object.expires") { typed(r.expires) }
observe("head_object.expires_string") { typed(r.expires_string) }
observe("head_object.website_redirect_location") { typed(r.website_redirect_location) }
observe("head_object.server_side_encryption") { typed(r.server_side_encryption) }
observe("head_object.metadata") { typed(r.metadata) }
observe("head_object.sse_customer_algorithm") { typed(r.sse_customer_algorithm) }
observe("head_object.sse_customer_key_md5") { typed(r.sse_customer_key_md5) }
observe("head_object.ssekms_key_id") { typed(r.ssekms_key_id) }
observe("head_object.bucket_key_enabled") { typed(r.bucket_key_enabled) }
observe("head_object.storage_class") { typed(r.storage_class) }
observe("head_object.request_charged") { typed(r.request_charged) }
observe("head_object.replication_status") { typed(r.replication_status) }
observe("head_object.parts_count") { typed(r.parts_count) }
observe("head_object.tag_count") { typed(r.tag_count) }
observe("head_object.object_lock_mode") { typed(r.object_lock_mode) }
observe("head_object.object_lock_retain_until_date") { typed(r.object_lock_retain_until_date) }
observe("head_object.object_lock_legal_hold_status") { typed(r.object_lock_legal_hold_status) }

c = peer_client("surface-get_object")
r = c.get_object({:bucket => "bucket", :key => "object"})
observe("get_object/response") { r.class.name }
observe("get_object/data") { r.data.class.name }
observe("get_object/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("get_object.body") { v = r.body; [v.class.name, v.read] }
observe("get_object.delete_marker") { typed(r.delete_marker) }
observe("get_object.accept_ranges") { typed(r.accept_ranges) }
observe("get_object.expiration") { typed(r.expiration) }
observe("get_object.restore") { typed(r.restore) }
observe("get_object.last_modified") { typed(r.last_modified) }
observe("get_object.content_length") { typed(r.content_length) }
observe("get_object.etag") { typed(r.etag) }
observe("get_object.checksum_crc32") { typed(r.checksum_crc32) }
observe("get_object.checksum_crc32c") { typed(r.checksum_crc32c) }
observe("get_object.checksum_crc64nvme") { typed(r.checksum_crc64nvme) }
observe("get_object.checksum_sha1") { typed(r.checksum_sha1) }
observe("get_object.checksum_sha256") { typed(r.checksum_sha256) }
observe("get_object.checksum_sha512") { typed(r.checksum_sha512) }
observe("get_object.checksum_md5") { typed(r.checksum_md5) }
observe("get_object.checksum_xxhash64") { typed(r.checksum_xxhash64) }
observe("get_object.checksum_xxhash3") { typed(r.checksum_xxhash3) }
observe("get_object.checksum_xxhash128") { typed(r.checksum_xxhash128) }
observe("get_object.checksum_type") { typed(r.checksum_type) }
observe("get_object.missing_meta") { typed(r.missing_meta) }
observe("get_object.version_id") { typed(r.version_id) }
observe("get_object.cache_control") { typed(r.cache_control) }
observe("get_object.content_disposition") { typed(r.content_disposition) }
observe("get_object.content_encoding") { typed(r.content_encoding) }
observe("get_object.content_language") { typed(r.content_language) }
observe("get_object.content_range") { typed(r.content_range) }
observe("get_object.content_type") { typed(r.content_type) }
observe("get_object.expires") { typed(r.expires) }
observe("get_object.expires_string") { typed(r.expires_string) }
observe("get_object.website_redirect_location") { typed(r.website_redirect_location) }
observe("get_object.server_side_encryption") { typed(r.server_side_encryption) }
observe("get_object.metadata") { typed(r.metadata) }
observe("get_object.sse_customer_algorithm") { typed(r.sse_customer_algorithm) }
observe("get_object.sse_customer_key_md5") { typed(r.sse_customer_key_md5) }
observe("get_object.ssekms_key_id") { typed(r.ssekms_key_id) }
observe("get_object.bucket_key_enabled") { typed(r.bucket_key_enabled) }
observe("get_object.storage_class") { typed(r.storage_class) }
observe("get_object.request_charged") { typed(r.request_charged) }
observe("get_object.replication_status") { typed(r.replication_status) }
observe("get_object.parts_count") { typed(r.parts_count) }
observe("get_object.tag_count") { typed(r.tag_count) }
observe("get_object.object_lock_mode") { typed(r.object_lock_mode) }
observe("get_object.object_lock_retain_until_date") { typed(r.object_lock_retain_until_date) }
observe("get_object.object_lock_legal_hold_status") { typed(r.object_lock_legal_hold_status) }

c = peer_client("surface-put_object")
r = c.put_object({:body => "payload", :bucket => "bucket", :key => "object"})
observe("put_object/response") { r.class.name }
observe("put_object/data") { r.data.class.name }
observe("put_object/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("put_object.expiration") { typed(r.expiration) }
observe("put_object.etag") { typed(r.etag) }
observe("put_object.checksum_crc32") { typed(r.checksum_crc32) }
observe("put_object.checksum_crc32c") { typed(r.checksum_crc32c) }
observe("put_object.checksum_crc64nvme") { typed(r.checksum_crc64nvme) }
observe("put_object.checksum_sha1") { typed(r.checksum_sha1) }
observe("put_object.checksum_sha256") { typed(r.checksum_sha256) }
observe("put_object.checksum_sha512") { typed(r.checksum_sha512) }
observe("put_object.checksum_md5") { typed(r.checksum_md5) }
observe("put_object.checksum_xxhash64") { typed(r.checksum_xxhash64) }
observe("put_object.checksum_xxhash3") { typed(r.checksum_xxhash3) }
observe("put_object.checksum_xxhash128") { typed(r.checksum_xxhash128) }
observe("put_object.checksum_type") { typed(r.checksum_type) }
observe("put_object.server_side_encryption") { typed(r.server_side_encryption) }
observe("put_object.version_id") { typed(r.version_id) }
observe("put_object.sse_customer_algorithm") { typed(r.sse_customer_algorithm) }
observe("put_object.sse_customer_key_md5") { typed(r.sse_customer_key_md5) }
observe("put_object.ssekms_key_id") { typed(r.ssekms_key_id) }
observe("put_object.ssekms_encryption_context") { typed(r.ssekms_encryption_context) }
observe("put_object.bucket_key_enabled") { typed(r.bucket_key_enabled) }
observe("put_object.size") { typed(r.size) }
observe("put_object.request_charged") { typed(r.request_charged) }

c = peer_client("surface-delete_object")
r = c.delete_object({:bucket => "bucket", :key => "object"})
observe("delete_object/response") { r.class.name }
observe("delete_object/data") { r.data.class.name }
observe("delete_object/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("delete_object.delete_marker") { typed(r.delete_marker) }
observe("delete_object.version_id") { typed(r.version_id) }
observe("delete_object.request_charged") { typed(r.request_charged) }

c = peer_client("surface-delete_objects")
r = c.delete_objects({:bucket => "bucket", :delete => {:objects => [{:key => "object"}], :quiet => false}})
observe("delete_objects/response") { r.class.name }
observe("delete_objects/data") { r.data.class.name }
observe("delete_objects/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("delete_objects.deleted") { v = r.deleted; [v.class.name, v.size] }
observe("delete_objects.deleted[0]") { r.deleted.first.class.name }
observe("delete_objects.deleted[0].key") { typed(r.deleted.first.key) }
observe("delete_objects.deleted[0].version_id") { typed(r.deleted.first.version_id) }
observe("delete_objects.deleted[0].delete_marker") { typed(r.deleted.first.delete_marker) }
observe("delete_objects.deleted[0].delete_marker_version_id") { typed(r.deleted.first.delete_marker_version_id) }
observe("delete_objects.request_charged") { typed(r.request_charged) }
observe("delete_objects.errors") { v = r.errors; [v.class.name, v.size] }
observe("delete_objects.errors[0]") { r.errors.first.class.name }
observe("delete_objects.errors[0].key") { typed(r.errors.first.key) }
observe("delete_objects.errors[0].version_id") { typed(r.errors.first.version_id) }
observe("delete_objects.errors[0].code") { typed(r.errors.first.code) }
observe("delete_objects.errors[0].message") { typed(r.errors.first.message) }

c = peer_client("surface-copy_object")
r = c.copy_object({:bucket => "bucket", :copy_source => "bucket/source%20key?versionId=v%2B1", :key => "object"})
observe("copy_object/response") { r.class.name }
observe("copy_object/data") { r.data.class.name }
observe("copy_object/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("copy_object.copy_object_result") { r.copy_object_result.class.name }
observe("copy_object.copy_object_result.etag") { typed(r.copy_object_result.etag) }
observe("copy_object.copy_object_result.last_modified") { typed(r.copy_object_result.last_modified) }
observe("copy_object.copy_object_result.checksum_type") { typed(r.copy_object_result.checksum_type) }
observe("copy_object.copy_object_result.checksum_crc32") { typed(r.copy_object_result.checksum_crc32) }
observe("copy_object.copy_object_result.checksum_crc32c") { typed(r.copy_object_result.checksum_crc32c) }
observe("copy_object.copy_object_result.checksum_crc64nvme") { typed(r.copy_object_result.checksum_crc64nvme) }
observe("copy_object.copy_object_result.checksum_sha1") { typed(r.copy_object_result.checksum_sha1) }
observe("copy_object.copy_object_result.checksum_sha256") { typed(r.copy_object_result.checksum_sha256) }
observe("copy_object.copy_object_result.checksum_sha512") { typed(r.copy_object_result.checksum_sha512) }
observe("copy_object.copy_object_result.checksum_md5") { typed(r.copy_object_result.checksum_md5) }
observe("copy_object.copy_object_result.checksum_xxhash64") { typed(r.copy_object_result.checksum_xxhash64) }
observe("copy_object.copy_object_result.checksum_xxhash3") { typed(r.copy_object_result.checksum_xxhash3) }
observe("copy_object.copy_object_result.checksum_xxhash128") { typed(r.copy_object_result.checksum_xxhash128) }
observe("copy_object.expiration") { typed(r.expiration) }
observe("copy_object.copy_source_version_id") { typed(r.copy_source_version_id) }
observe("copy_object.version_id") { typed(r.version_id) }
observe("copy_object.server_side_encryption") { typed(r.server_side_encryption) }
observe("copy_object.sse_customer_algorithm") { typed(r.sse_customer_algorithm) }
observe("copy_object.sse_customer_key_md5") { typed(r.sse_customer_key_md5) }
observe("copy_object.ssekms_key_id") { typed(r.ssekms_key_id) }
observe("copy_object.ssekms_encryption_context") { typed(r.ssekms_encryption_context) }
observe("copy_object.bucket_key_enabled") { typed(r.bucket_key_enabled) }
observe("copy_object.request_charged") { typed(r.request_charged) }

c = peer_client("surface-list_objects_v2")
r = c.list_objects_v2({:bucket => "bucket"})
observe("list_objects_v2/response") { r.class.name }
observe("list_objects_v2/data") { r.data.class.name }
observe("list_objects_v2/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("list_objects_v2.is_truncated") { typed(r.is_truncated) }
observe("list_objects_v2.contents") { v = r.contents; [v.class.name, v.size] }
observe("list_objects_v2.contents[0]") { r.contents.first.class.name }
observe("list_objects_v2.contents[0].key") { typed(r.contents.first.key) }
observe("list_objects_v2.contents[0].last_modified") { typed(r.contents.first.last_modified) }
observe("list_objects_v2.contents[0].etag") { typed(r.contents.first.etag) }
observe("list_objects_v2.contents[0].checksum_algorithm") { v = r.contents.first.checksum_algorithm; [v.class.name, v.size] }
observe("list_objects_v2.contents[0].checksum_algorithm[0]") { typed(r.contents.first.checksum_algorithm.first) }
observe("list_objects_v2.contents[0].checksum_type") { typed(r.contents.first.checksum_type) }
observe("list_objects_v2.contents[0].size") { typed(r.contents.first.size) }
observe("list_objects_v2.contents[0].storage_class") { typed(r.contents.first.storage_class) }
observe("list_objects_v2.contents[0].owner") { r.contents.first.owner.class.name }
observe("list_objects_v2.contents[0].owner.display_name") { typed(r.contents.first.owner.display_name) }
observe("list_objects_v2.contents[0].owner.id") { typed(r.contents.first.owner.id) }
observe("list_objects_v2.contents[0].restore_status") { r.contents.first.restore_status.class.name }
observe("list_objects_v2.contents[0].restore_status.is_restore_in_progress") { typed(r.contents.first.restore_status.is_restore_in_progress) }
observe("list_objects_v2.contents[0].restore_status.restore_expiry_date") { typed(r.contents.first.restore_status.restore_expiry_date) }
observe("list_objects_v2.name") { typed(r.name) }
observe("list_objects_v2.prefix") { typed(r.prefix) }
observe("list_objects_v2.delimiter") { typed(r.delimiter) }
observe("list_objects_v2.max_keys") { typed(r.max_keys) }
observe("list_objects_v2.common_prefixes") { v = r.common_prefixes; [v.class.name, v.size] }
observe("list_objects_v2.common_prefixes[0]") { r.common_prefixes.first.class.name }
observe("list_objects_v2.common_prefixes[0].prefix") { typed(r.common_prefixes.first.prefix) }
observe("list_objects_v2.encoding_type") { typed(r.encoding_type) }
observe("list_objects_v2.key_count") { typed(r.key_count) }
observe("list_objects_v2.continuation_token") { typed(r.continuation_token) }
observe("list_objects_v2.next_continuation_token") { typed(r.next_continuation_token) }
observe("list_objects_v2.start_after") { typed(r.start_after) }
observe("list_objects_v2.request_charged") { typed(r.request_charged) }

c = peer_client("surface-list_object_versions")
r = c.list_object_versions({:bucket => "bucket"})
observe("list_object_versions/response") { r.class.name }
observe("list_object_versions/data") { r.data.class.name }
observe("list_object_versions/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("list_object_versions.is_truncated") { typed(r.is_truncated) }
observe("list_object_versions.key_marker") { typed(r.key_marker) }
observe("list_object_versions.version_id_marker") { typed(r.version_id_marker) }
observe("list_object_versions.next_key_marker") { typed(r.next_key_marker) }
observe("list_object_versions.next_version_id_marker") { typed(r.next_version_id_marker) }
observe("list_object_versions.versions") { v = r.versions; [v.class.name, v.size] }
observe("list_object_versions.versions[0]") { r.versions.first.class.name }
observe("list_object_versions.versions[0].etag") { typed(r.versions.first.etag) }
observe("list_object_versions.versions[0].checksum_algorithm") { v = r.versions.first.checksum_algorithm; [v.class.name, v.size] }
observe("list_object_versions.versions[0].checksum_algorithm[0]") { typed(r.versions.first.checksum_algorithm.first) }
observe("list_object_versions.versions[0].checksum_type") { typed(r.versions.first.checksum_type) }
observe("list_object_versions.versions[0].size") { typed(r.versions.first.size) }
observe("list_object_versions.versions[0].storage_class") { typed(r.versions.first.storage_class) }
observe("list_object_versions.versions[0].key") { typed(r.versions.first.key) }
observe("list_object_versions.versions[0].version_id") { typed(r.versions.first.version_id) }
observe("list_object_versions.versions[0].is_latest") { typed(r.versions.first.is_latest) }
observe("list_object_versions.versions[0].last_modified") { typed(r.versions.first.last_modified) }
observe("list_object_versions.versions[0].owner") { r.versions.first.owner.class.name }
observe("list_object_versions.versions[0].owner.display_name") { typed(r.versions.first.owner.display_name) }
observe("list_object_versions.versions[0].owner.id") { typed(r.versions.first.owner.id) }
observe("list_object_versions.versions[0].restore_status") { r.versions.first.restore_status.class.name }
observe("list_object_versions.versions[0].restore_status.is_restore_in_progress") { typed(r.versions.first.restore_status.is_restore_in_progress) }
observe("list_object_versions.versions[0].restore_status.restore_expiry_date") { typed(r.versions.first.restore_status.restore_expiry_date) }
observe("list_object_versions.delete_markers") { v = r.delete_markers; [v.class.name, v.size] }
observe("list_object_versions.delete_markers[0]") { r.delete_markers.first.class.name }
observe("list_object_versions.delete_markers[0].owner") { r.delete_markers.first.owner.class.name }
observe("list_object_versions.delete_markers[0].owner.display_name") { typed(r.delete_markers.first.owner.display_name) }
observe("list_object_versions.delete_markers[0].owner.id") { typed(r.delete_markers.first.owner.id) }
observe("list_object_versions.delete_markers[0].key") { typed(r.delete_markers.first.key) }
observe("list_object_versions.delete_markers[0].version_id") { typed(r.delete_markers.first.version_id) }
observe("list_object_versions.delete_markers[0].is_latest") { typed(r.delete_markers.first.is_latest) }
observe("list_object_versions.delete_markers[0].last_modified") { typed(r.delete_markers.first.last_modified) }
observe("list_object_versions.name") { typed(r.name) }
observe("list_object_versions.prefix") { typed(r.prefix) }
observe("list_object_versions.delimiter") { typed(r.delimiter) }
observe("list_object_versions.max_keys") { typed(r.max_keys) }
observe("list_object_versions.common_prefixes") { v = r.common_prefixes; [v.class.name, v.size] }
observe("list_object_versions.common_prefixes[0]") { r.common_prefixes.first.class.name }
observe("list_object_versions.common_prefixes[0].prefix") { typed(r.common_prefixes.first.prefix) }
observe("list_object_versions.encoding_type") { typed(r.encoding_type) }
observe("list_object_versions.request_charged") { typed(r.request_charged) }

c = peer_client("surface-create_multipart_upload")
r = c.create_multipart_upload({:bucket => "bucket", :key => "object"})
observe("create_multipart_upload/response") { r.class.name }
observe("create_multipart_upload/data") { r.data.class.name }
observe("create_multipart_upload/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("create_multipart_upload.abort_date") { typed(r.abort_date) }
observe("create_multipart_upload.abort_rule_id") { typed(r.abort_rule_id) }
observe("create_multipart_upload.bucket") { typed(r.bucket) }
observe("create_multipart_upload.key") { typed(r.key) }
observe("create_multipart_upload.upload_id") { typed(r.upload_id) }
observe("create_multipart_upload.server_side_encryption") { typed(r.server_side_encryption) }
observe("create_multipart_upload.sse_customer_algorithm") { typed(r.sse_customer_algorithm) }
observe("create_multipart_upload.sse_customer_key_md5") { typed(r.sse_customer_key_md5) }
observe("create_multipart_upload.ssekms_key_id") { typed(r.ssekms_key_id) }
observe("create_multipart_upload.ssekms_encryption_context") { typed(r.ssekms_encryption_context) }
observe("create_multipart_upload.bucket_key_enabled") { typed(r.bucket_key_enabled) }
observe("create_multipart_upload.request_charged") { typed(r.request_charged) }
observe("create_multipart_upload.checksum_algorithm") { typed(r.checksum_algorithm) }
observe("create_multipart_upload.checksum_type") { typed(r.checksum_type) }

c = peer_client("surface-upload_part")
r = c.upload_part({:body => "payload", :bucket => "bucket", :key => "object", :part_number => 1, :upload_id => "sample"})
observe("upload_part/response") { r.class.name }
observe("upload_part/data") { r.data.class.name }
observe("upload_part/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("upload_part.server_side_encryption") { typed(r.server_side_encryption) }
observe("upload_part.etag") { typed(r.etag) }
observe("upload_part.checksum_crc32") { typed(r.checksum_crc32) }
observe("upload_part.checksum_crc32c") { typed(r.checksum_crc32c) }
observe("upload_part.checksum_crc64nvme") { typed(r.checksum_crc64nvme) }
observe("upload_part.checksum_sha1") { typed(r.checksum_sha1) }
observe("upload_part.checksum_sha256") { typed(r.checksum_sha256) }
observe("upload_part.checksum_sha512") { typed(r.checksum_sha512) }
observe("upload_part.checksum_md5") { typed(r.checksum_md5) }
observe("upload_part.checksum_xxhash64") { typed(r.checksum_xxhash64) }
observe("upload_part.checksum_xxhash3") { typed(r.checksum_xxhash3) }
observe("upload_part.checksum_xxhash128") { typed(r.checksum_xxhash128) }
observe("upload_part.sse_customer_algorithm") { typed(r.sse_customer_algorithm) }
observe("upload_part.sse_customer_key_md5") { typed(r.sse_customer_key_md5) }
observe("upload_part.ssekms_key_id") { typed(r.ssekms_key_id) }
observe("upload_part.bucket_key_enabled") { typed(r.bucket_key_enabled) }
observe("upload_part.request_charged") { typed(r.request_charged) }

c = peer_client("surface-upload_part_copy")
r = c.upload_part_copy({:bucket => "bucket", :copy_source => "bucket/source%20key?versionId=v%2B1", :key => "object", :part_number => 1, :upload_id => "sample"})
observe("upload_part_copy/response") { r.class.name }
observe("upload_part_copy/data") { r.data.class.name }
observe("upload_part_copy/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("upload_part_copy.copy_source_version_id") { typed(r.copy_source_version_id) }
observe("upload_part_copy.copy_part_result") { r.copy_part_result.class.name }
observe("upload_part_copy.copy_part_result.etag") { typed(r.copy_part_result.etag) }
observe("upload_part_copy.copy_part_result.last_modified") { typed(r.copy_part_result.last_modified) }
observe("upload_part_copy.copy_part_result.checksum_crc32") { typed(r.copy_part_result.checksum_crc32) }
observe("upload_part_copy.copy_part_result.checksum_crc32c") { typed(r.copy_part_result.checksum_crc32c) }
observe("upload_part_copy.copy_part_result.checksum_crc64nvme") { typed(r.copy_part_result.checksum_crc64nvme) }
observe("upload_part_copy.copy_part_result.checksum_sha1") { typed(r.copy_part_result.checksum_sha1) }
observe("upload_part_copy.copy_part_result.checksum_sha256") { typed(r.copy_part_result.checksum_sha256) }
observe("upload_part_copy.copy_part_result.checksum_sha512") { typed(r.copy_part_result.checksum_sha512) }
observe("upload_part_copy.copy_part_result.checksum_md5") { typed(r.copy_part_result.checksum_md5) }
observe("upload_part_copy.copy_part_result.checksum_xxhash64") { typed(r.copy_part_result.checksum_xxhash64) }
observe("upload_part_copy.copy_part_result.checksum_xxhash3") { typed(r.copy_part_result.checksum_xxhash3) }
observe("upload_part_copy.copy_part_result.checksum_xxhash128") { typed(r.copy_part_result.checksum_xxhash128) }
observe("upload_part_copy.server_side_encryption") { typed(r.server_side_encryption) }
observe("upload_part_copy.sse_customer_algorithm") { typed(r.sse_customer_algorithm) }
observe("upload_part_copy.sse_customer_key_md5") { typed(r.sse_customer_key_md5) }
observe("upload_part_copy.ssekms_key_id") { typed(r.ssekms_key_id) }
observe("upload_part_copy.bucket_key_enabled") { typed(r.bucket_key_enabled) }
observe("upload_part_copy.request_charged") { typed(r.request_charged) }

c = peer_client("surface-complete_multipart_upload")
r = c.complete_multipart_upload({:bucket => "bucket", :key => "object", :multipart_upload => {:parts => [{:part_number => 1, :etag => "\"sample\""}]}, :upload_id => "sample"})
observe("complete_multipart_upload/response") { r.class.name }
observe("complete_multipart_upload/data") { r.data.class.name }
observe("complete_multipart_upload/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("complete_multipart_upload.location") { typed(r.location) }
observe("complete_multipart_upload.bucket") { typed(r.bucket) }
observe("complete_multipart_upload.key") { typed(r.key) }
observe("complete_multipart_upload.expiration") { typed(r.expiration) }
observe("complete_multipart_upload.etag") { typed(r.etag) }
observe("complete_multipart_upload.checksum_crc32") { typed(r.checksum_crc32) }
observe("complete_multipart_upload.checksum_crc32c") { typed(r.checksum_crc32c) }
observe("complete_multipart_upload.checksum_crc64nvme") { typed(r.checksum_crc64nvme) }
observe("complete_multipart_upload.checksum_sha1") { typed(r.checksum_sha1) }
observe("complete_multipart_upload.checksum_sha256") { typed(r.checksum_sha256) }
observe("complete_multipart_upload.checksum_sha512") { typed(r.checksum_sha512) }
observe("complete_multipart_upload.checksum_md5") { typed(r.checksum_md5) }
observe("complete_multipart_upload.checksum_xxhash64") { typed(r.checksum_xxhash64) }
observe("complete_multipart_upload.checksum_xxhash3") { typed(r.checksum_xxhash3) }
observe("complete_multipart_upload.checksum_xxhash128") { typed(r.checksum_xxhash128) }
observe("complete_multipart_upload.checksum_type") { typed(r.checksum_type) }
observe("complete_multipart_upload.server_side_encryption") { typed(r.server_side_encryption) }
observe("complete_multipart_upload.version_id") { typed(r.version_id) }
observe("complete_multipart_upload.ssekms_key_id") { typed(r.ssekms_key_id) }
observe("complete_multipart_upload.bucket_key_enabled") { typed(r.bucket_key_enabled) }
observe("complete_multipart_upload.request_charged") { typed(r.request_charged) }

c = peer_client("surface-abort_multipart_upload")
r = c.abort_multipart_upload({:bucket => "bucket", :key => "object", :upload_id => "sample"})
observe("abort_multipart_upload/response") { r.class.name }
observe("abort_multipart_upload/data") { r.data.class.name }
observe("abort_multipart_upload/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("abort_multipart_upload.request_charged") { typed(r.request_charged) }

c = peer_client("surface-put_object_tagging")
r = c.put_object_tagging({:bucket => "bucket", :key => "object", :tagging => {:tag_set => [{:key => "color", :value => "blue"}]}})
observe("put_object_tagging/response") { r.class.name }
observe("put_object_tagging/data") { r.data.class.name }
observe("put_object_tagging/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("put_object_tagging.version_id") { typed(r.version_id) }

c = peer_client("surface-get_object_tagging")
r = c.get_object_tagging({:bucket => "bucket", :key => "object"})
observe("get_object_tagging/response") { r.class.name }
observe("get_object_tagging/data") { r.data.class.name }
observe("get_object_tagging/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("get_object_tagging.version_id") { typed(r.version_id) }
observe("get_object_tagging.tag_set") { v = r.tag_set; [v.class.name, v.size] }
observe("get_object_tagging.tag_set[0]") { r.tag_set.first.class.name }
observe("get_object_tagging.tag_set[0].key") { typed(r.tag_set.first.key) }
observe("get_object_tagging.tag_set[0].value") { typed(r.tag_set.first.value) }

c = peer_client("surface-get_object_attributes")
r = c.get_object_attributes({:bucket => "bucket", :key => "object", :object_attributes => ["ObjectSize"]})
observe("get_object_attributes/response") { r.class.name }
observe("get_object_attributes/data") { r.data.class.name }
observe("get_object_attributes/size") { [r.respond_to?(:size), r.size, r.members.size] }
observe("get_object_attributes.delete_marker") { typed(r.delete_marker) }
observe("get_object_attributes.last_modified") { typed(r.last_modified) }
observe("get_object_attributes.version_id") { typed(r.version_id) }
observe("get_object_attributes.request_charged") { typed(r.request_charged) }
observe("get_object_attributes.etag") { typed(r.etag) }
observe("get_object_attributes.checksum") { r.checksum.class.name }
observe("get_object_attributes.checksum.checksum_crc32") { typed(r.checksum.checksum_crc32) }
observe("get_object_attributes.checksum.checksum_crc32c") { typed(r.checksum.checksum_crc32c) }
observe("get_object_attributes.checksum.checksum_crc64nvme") { typed(r.checksum.checksum_crc64nvme) }
observe("get_object_attributes.checksum.checksum_sha1") { typed(r.checksum.checksum_sha1) }
observe("get_object_attributes.checksum.checksum_sha256") { typed(r.checksum.checksum_sha256) }
observe("get_object_attributes.checksum.checksum_sha512") { typed(r.checksum.checksum_sha512) }
observe("get_object_attributes.checksum.checksum_md5") { typed(r.checksum.checksum_md5) }
observe("get_object_attributes.checksum.checksum_xxhash64") { typed(r.checksum.checksum_xxhash64) }
observe("get_object_attributes.checksum.checksum_xxhash3") { typed(r.checksum.checksum_xxhash3) }
observe("get_object_attributes.checksum.checksum_xxhash128") { typed(r.checksum.checksum_xxhash128) }
observe("get_object_attributes.checksum.checksum_type") { typed(r.checksum.checksum_type) }
observe("get_object_attributes.object_parts") { r.object_parts.class.name }
observe("get_object_attributes.object_parts.total_parts_count") { typed(r.object_parts.total_parts_count) }
observe("get_object_attributes.object_parts.part_number_marker") { typed(r.object_parts.part_number_marker) }
observe("get_object_attributes.object_parts.next_part_number_marker") { typed(r.object_parts.next_part_number_marker) }
observe("get_object_attributes.object_parts.max_parts") { typed(r.object_parts.max_parts) }
observe("get_object_attributes.object_parts.is_truncated") { typed(r.object_parts.is_truncated) }
observe("get_object_attributes.object_parts.parts") { v = r.object_parts.parts; [v.class.name, v.size] }
observe("get_object_attributes.object_parts.parts[0]") { r.object_parts.parts.first.class.name }
observe("get_object_attributes.object_parts.parts[0].part_number") { typed(r.object_parts.parts.first.part_number) }
observe("get_object_attributes.object_parts.parts[0].size") { typed(r.object_parts.parts.first.size) }
observe("get_object_attributes.object_parts.parts[0].checksum_crc32") { typed(r.object_parts.parts.first.checksum_crc32) }
observe("get_object_attributes.object_parts.parts[0].checksum_crc32c") { typed(r.object_parts.parts.first.checksum_crc32c) }
observe("get_object_attributes.object_parts.parts[0].checksum_crc64nvme") { typed(r.object_parts.parts.first.checksum_crc64nvme) }
observe("get_object_attributes.object_parts.parts[0].checksum_sha1") { typed(r.object_parts.parts.first.checksum_sha1) }
observe("get_object_attributes.object_parts.parts[0].checksum_sha256") { typed(r.object_parts.parts.first.checksum_sha256) }
observe("get_object_attributes.object_parts.parts[0].checksum_sha512") { typed(r.object_parts.parts.first.checksum_sha512) }
observe("get_object_attributes.object_parts.parts[0].checksum_md5") { typed(r.object_parts.parts.first.checksum_md5) }
observe("get_object_attributes.object_parts.parts[0].checksum_xxhash64") { typed(r.object_parts.parts.first.checksum_xxhash64) }
observe("get_object_attributes.object_parts.parts[0].checksum_xxhash3") { typed(r.object_parts.parts.first.checksum_xxhash3) }
observe("get_object_attributes.object_parts.parts[0].checksum_xxhash128") { typed(r.object_parts.parts.first.checksum_xxhash128) }
observe("get_object_attributes.storage_class") { typed(r.storage_class) }
observe("get_object_attributes.object_size") { typed(r.object_size) }
