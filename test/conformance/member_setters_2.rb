require_relative "common"

def check_get_object
  result = peer_client("surface-get_object").get_object({:bucket => "bucket", :key => "object"})
  previous_body = result.body
  result.body = nil
  raise 'body assignment' unless result.data[:body].nil?
  result.data.body = previous_body
  raise 'body data assignment' unless result.body == previous_body
  previous_delete_marker = result.delete_marker
  result.delete_marker = nil
  raise 'delete_marker assignment' unless result.data[:delete_marker].nil?
  result.data.delete_marker = previous_delete_marker
  raise 'delete_marker data assignment' unless result.delete_marker == previous_delete_marker
  previous_accept_ranges = result.accept_ranges
  result.accept_ranges = nil
  raise 'accept_ranges assignment' unless result.data[:accept_ranges].nil?
  result.data.accept_ranges = previous_accept_ranges
  raise 'accept_ranges data assignment' unless result.accept_ranges == previous_accept_ranges
  previous_expiration = result.expiration
  result.expiration = nil
  raise 'expiration assignment' unless result.data[:expiration].nil?
  result.data.expiration = previous_expiration
  raise 'expiration data assignment' unless result.expiration == previous_expiration
  previous_restore = result.restore
  result.restore = nil
  raise 'restore assignment' unless result.data[:restore].nil?
  result.data.restore = previous_restore
  raise 'restore data assignment' unless result.restore == previous_restore
  previous_last_modified = result.last_modified
  result.last_modified = nil
  raise 'last_modified assignment' unless result.data[:last_modified].nil?
  result.data.last_modified = previous_last_modified
  raise 'last_modified data assignment' unless result.last_modified == previous_last_modified
  previous_content_length = result.content_length
  result.content_length = nil
  raise 'content_length assignment' unless result.data[:content_length].nil?
  result.data.content_length = previous_content_length
  raise 'content_length data assignment' unless result.content_length == previous_content_length
  previous_etag = result.etag
  result.etag = nil
  raise 'etag assignment' unless result.data[:etag].nil?
  result.data.etag = previous_etag
  raise 'etag data assignment' unless result.etag == previous_etag
  previous_checksum_crc32 = result.checksum_crc32
  result.checksum_crc32 = nil
  raise 'checksum_crc32 assignment' unless result.data[:checksum_crc32].nil?
  result.data.checksum_crc32 = previous_checksum_crc32
  raise 'checksum_crc32 data assignment' unless result.checksum_crc32 == previous_checksum_crc32
  previous_checksum_crc32c = result.checksum_crc32c
  result.checksum_crc32c = nil
  raise 'checksum_crc32c assignment' unless result.data[:checksum_crc32c].nil?
  result.data.checksum_crc32c = previous_checksum_crc32c
  raise 'checksum_crc32c data assignment' unless result.checksum_crc32c == previous_checksum_crc32c
  previous_checksum_crc64nvme = result.checksum_crc64nvme
  result.checksum_crc64nvme = nil
  raise 'checksum_crc64nvme assignment' unless result.data[:checksum_crc64nvme].nil?
  result.data.checksum_crc64nvme = previous_checksum_crc64nvme
  raise 'checksum_crc64nvme data assignment' unless result.checksum_crc64nvme == previous_checksum_crc64nvme
  previous_checksum_sha1 = result.checksum_sha1
  result.checksum_sha1 = nil
  raise 'checksum_sha1 assignment' unless result.data[:checksum_sha1].nil?
  result.data.checksum_sha1 = previous_checksum_sha1
  raise 'checksum_sha1 data assignment' unless result.checksum_sha1 == previous_checksum_sha1
  previous_checksum_sha256 = result.checksum_sha256
  result.checksum_sha256 = nil
  raise 'checksum_sha256 assignment' unless result.data[:checksum_sha256].nil?
  result.data.checksum_sha256 = previous_checksum_sha256
  raise 'checksum_sha256 data assignment' unless result.checksum_sha256 == previous_checksum_sha256
  previous_checksum_sha512 = result.checksum_sha512
  result.checksum_sha512 = nil
  raise 'checksum_sha512 assignment' unless result.data[:checksum_sha512].nil?
  result.data.checksum_sha512 = previous_checksum_sha512
  raise 'checksum_sha512 data assignment' unless result.checksum_sha512 == previous_checksum_sha512
  previous_checksum_md5 = result.checksum_md5
  result.checksum_md5 = nil
  raise 'checksum_md5 assignment' unless result.data[:checksum_md5].nil?
  result.data.checksum_md5 = previous_checksum_md5
  raise 'checksum_md5 data assignment' unless result.checksum_md5 == previous_checksum_md5
  previous_checksum_xxhash64 = result.checksum_xxhash64
  result.checksum_xxhash64 = nil
  raise 'checksum_xxhash64 assignment' unless result.data[:checksum_xxhash64].nil?
  result.data.checksum_xxhash64 = previous_checksum_xxhash64
  raise 'checksum_xxhash64 data assignment' unless result.checksum_xxhash64 == previous_checksum_xxhash64
  previous_checksum_xxhash3 = result.checksum_xxhash3
  result.checksum_xxhash3 = nil
  raise 'checksum_xxhash3 assignment' unless result.data[:checksum_xxhash3].nil?
  result.data.checksum_xxhash3 = previous_checksum_xxhash3
  raise 'checksum_xxhash3 data assignment' unless result.checksum_xxhash3 == previous_checksum_xxhash3
  previous_checksum_xxhash128 = result.checksum_xxhash128
  result.checksum_xxhash128 = nil
  raise 'checksum_xxhash128 assignment' unless result.data[:checksum_xxhash128].nil?
  result.data.checksum_xxhash128 = previous_checksum_xxhash128
  raise 'checksum_xxhash128 data assignment' unless result.checksum_xxhash128 == previous_checksum_xxhash128
  previous_checksum_type = result.checksum_type
  result.checksum_type = nil
  raise 'checksum_type assignment' unless result.data[:checksum_type].nil?
  result.data.checksum_type = previous_checksum_type
  raise 'checksum_type data assignment' unless result.checksum_type == previous_checksum_type
  previous_missing_meta = result.missing_meta
  result.missing_meta = nil
  raise 'missing_meta assignment' unless result.data[:missing_meta].nil?
  result.data.missing_meta = previous_missing_meta
  raise 'missing_meta data assignment' unless result.missing_meta == previous_missing_meta
  previous_version_id = result.version_id
  result.version_id = nil
  raise 'version_id assignment' unless result.data[:version_id].nil?
  result.data.version_id = previous_version_id
  raise 'version_id data assignment' unless result.version_id == previous_version_id
  previous_cache_control = result.cache_control
  result.cache_control = nil
  raise 'cache_control assignment' unless result.data[:cache_control].nil?
  result.data.cache_control = previous_cache_control
  raise 'cache_control data assignment' unless result.cache_control == previous_cache_control
  previous_content_disposition = result.content_disposition
  result.content_disposition = nil
  raise 'content_disposition assignment' unless result.data[:content_disposition].nil?
  result.data.content_disposition = previous_content_disposition
  raise 'content_disposition data assignment' unless result.content_disposition == previous_content_disposition
  previous_content_encoding = result.content_encoding
  result.content_encoding = nil
  raise 'content_encoding assignment' unless result.data[:content_encoding].nil?
  result.data.content_encoding = previous_content_encoding
  raise 'content_encoding data assignment' unless result.content_encoding == previous_content_encoding
  previous_content_language = result.content_language
  result.content_language = nil
  raise 'content_language assignment' unless result.data[:content_language].nil?
  result.data.content_language = previous_content_language
  raise 'content_language data assignment' unless result.content_language == previous_content_language
  previous_content_range = result.content_range
  result.content_range = nil
  raise 'content_range assignment' unless result.data[:content_range].nil?
  result.data.content_range = previous_content_range
  raise 'content_range data assignment' unless result.content_range == previous_content_range
  previous_content_type = result.content_type
  result.content_type = nil
  raise 'content_type assignment' unless result.data[:content_type].nil?
  result.data.content_type = previous_content_type
  raise 'content_type data assignment' unless result.content_type == previous_content_type
  previous_expires = result.expires
  result.expires = nil
  raise 'expires assignment' unless result.data[:expires].nil?
  result.data.expires = previous_expires
  raise 'expires data assignment' unless result.expires == previous_expires
  previous_expires_string = result.expires_string
  result.expires_string = nil
  raise 'expires_string assignment' unless result.data[:expires_string].nil?
  result.data.expires_string = previous_expires_string
  raise 'expires_string data assignment' unless result.expires_string == previous_expires_string
  previous_website_redirect_location = result.website_redirect_location
  result.website_redirect_location = nil
  raise 'website_redirect_location assignment' unless result.data[:website_redirect_location].nil?
  result.data.website_redirect_location = previous_website_redirect_location
  raise 'website_redirect_location data assignment' unless result.website_redirect_location == previous_website_redirect_location
  previous_server_side_encryption = result.server_side_encryption
  result.server_side_encryption = nil
  raise 'server_side_encryption assignment' unless result.data[:server_side_encryption].nil?
  result.data.server_side_encryption = previous_server_side_encryption
  raise 'server_side_encryption data assignment' unless result.server_side_encryption == previous_server_side_encryption
  previous_metadata = result.metadata
  result.metadata = nil
  raise 'metadata assignment' unless result.data[:metadata].nil?
  result.data.metadata = previous_metadata
  raise 'metadata data assignment' unless result.metadata == previous_metadata
  previous_sse_customer_algorithm = result.sse_customer_algorithm
  result.sse_customer_algorithm = nil
  raise 'sse_customer_algorithm assignment' unless result.data[:sse_customer_algorithm].nil?
  result.data.sse_customer_algorithm = previous_sse_customer_algorithm
  raise 'sse_customer_algorithm data assignment' unless result.sse_customer_algorithm == previous_sse_customer_algorithm
  previous_sse_customer_key_md5 = result.sse_customer_key_md5
  result.sse_customer_key_md5 = nil
  raise 'sse_customer_key_md5 assignment' unless result.data[:sse_customer_key_md5].nil?
  result.data.sse_customer_key_md5 = previous_sse_customer_key_md5
  raise 'sse_customer_key_md5 data assignment' unless result.sse_customer_key_md5 == previous_sse_customer_key_md5
  previous_ssekms_key_id = result.ssekms_key_id
  result.ssekms_key_id = nil
  raise 'ssekms_key_id assignment' unless result.data[:ssekms_key_id].nil?
  result.data.ssekms_key_id = previous_ssekms_key_id
  raise 'ssekms_key_id data assignment' unless result.ssekms_key_id == previous_ssekms_key_id
  previous_bucket_key_enabled = result.bucket_key_enabled
  result.bucket_key_enabled = nil
  raise 'bucket_key_enabled assignment' unless result.data[:bucket_key_enabled].nil?
  result.data.bucket_key_enabled = previous_bucket_key_enabled
  raise 'bucket_key_enabled data assignment' unless result.bucket_key_enabled == previous_bucket_key_enabled
  previous_storage_class = result.storage_class
  result.storage_class = nil
  raise 'storage_class assignment' unless result.data[:storage_class].nil?
  result.data.storage_class = previous_storage_class
  raise 'storage_class data assignment' unless result.storage_class == previous_storage_class
  previous_request_charged = result.request_charged
  result.request_charged = nil
  raise 'request_charged assignment' unless result.data[:request_charged].nil?
  result.data.request_charged = previous_request_charged
  raise 'request_charged data assignment' unless result.request_charged == previous_request_charged
  previous_replication_status = result.replication_status
  result.replication_status = nil
  raise 'replication_status assignment' unless result.data[:replication_status].nil?
  result.data.replication_status = previous_replication_status
  raise 'replication_status data assignment' unless result.replication_status == previous_replication_status
  previous_parts_count = result.parts_count
  result.parts_count = nil
  raise 'parts_count assignment' unless result.data[:parts_count].nil?
  result.data.parts_count = previous_parts_count
  raise 'parts_count data assignment' unless result.parts_count == previous_parts_count
  previous_tag_count = result.tag_count
  result.tag_count = nil
  raise 'tag_count assignment' unless result.data[:tag_count].nil?
  result.data.tag_count = previous_tag_count
  raise 'tag_count data assignment' unless result.tag_count == previous_tag_count
  previous_object_lock_mode = result.object_lock_mode
  result.object_lock_mode = nil
  raise 'object_lock_mode assignment' unless result.data[:object_lock_mode].nil?
  result.data.object_lock_mode = previous_object_lock_mode
  raise 'object_lock_mode data assignment' unless result.object_lock_mode == previous_object_lock_mode
  previous_object_lock_retain_until_date = result.object_lock_retain_until_date
  result.object_lock_retain_until_date = nil
  raise 'object_lock_retain_until_date assignment' unless result.data[:object_lock_retain_until_date].nil?
  result.data.object_lock_retain_until_date = previous_object_lock_retain_until_date
  raise 'object_lock_retain_until_date data assignment' unless result.object_lock_retain_until_date == previous_object_lock_retain_until_date
  previous_object_lock_legal_hold_status = result.object_lock_legal_hold_status
  result.object_lock_legal_hold_status = nil
  raise 'object_lock_legal_hold_status assignment' unless result.data[:object_lock_legal_hold_status].nil?
  result.data.object_lock_legal_hold_status = previous_object_lock_legal_hold_status
  raise 'object_lock_legal_hold_status data assignment' unless result.object_lock_legal_hold_status == previous_object_lock_legal_hold_status
  [44, result.respond_to?(:size)]
end
observe("get_object") { check_get_object }

def check_copy_object
  result = peer_client("surface-copy_object").copy_object({:bucket => "bucket", :copy_source => "bucket/source%20key?versionId=v%2B1", :key => "object"})
  previous_copy_object_result = result.copy_object_result
  result.copy_object_result = nil
  raise 'copy_object_result assignment' unless result.data[:copy_object_result].nil?
  result.data.copy_object_result = previous_copy_object_result
  raise 'copy_object_result data assignment' unless result.copy_object_result == previous_copy_object_result
  previous_expiration = result.expiration
  result.expiration = nil
  raise 'expiration assignment' unless result.data[:expiration].nil?
  result.data.expiration = previous_expiration
  raise 'expiration data assignment' unless result.expiration == previous_expiration
  previous_copy_source_version_id = result.copy_source_version_id
  result.copy_source_version_id = nil
  raise 'copy_source_version_id assignment' unless result.data[:copy_source_version_id].nil?
  result.data.copy_source_version_id = previous_copy_source_version_id
  raise 'copy_source_version_id data assignment' unless result.copy_source_version_id == previous_copy_source_version_id
  previous_version_id = result.version_id
  result.version_id = nil
  raise 'version_id assignment' unless result.data[:version_id].nil?
  result.data.version_id = previous_version_id
  raise 'version_id data assignment' unless result.version_id == previous_version_id
  previous_server_side_encryption = result.server_side_encryption
  result.server_side_encryption = nil
  raise 'server_side_encryption assignment' unless result.data[:server_side_encryption].nil?
  result.data.server_side_encryption = previous_server_side_encryption
  raise 'server_side_encryption data assignment' unless result.server_side_encryption == previous_server_side_encryption
  previous_sse_customer_algorithm = result.sse_customer_algorithm
  result.sse_customer_algorithm = nil
  raise 'sse_customer_algorithm assignment' unless result.data[:sse_customer_algorithm].nil?
  result.data.sse_customer_algorithm = previous_sse_customer_algorithm
  raise 'sse_customer_algorithm data assignment' unless result.sse_customer_algorithm == previous_sse_customer_algorithm
  previous_sse_customer_key_md5 = result.sse_customer_key_md5
  result.sse_customer_key_md5 = nil
  raise 'sse_customer_key_md5 assignment' unless result.data[:sse_customer_key_md5].nil?
  result.data.sse_customer_key_md5 = previous_sse_customer_key_md5
  raise 'sse_customer_key_md5 data assignment' unless result.sse_customer_key_md5 == previous_sse_customer_key_md5
  previous_ssekms_key_id = result.ssekms_key_id
  result.ssekms_key_id = nil
  raise 'ssekms_key_id assignment' unless result.data[:ssekms_key_id].nil?
  result.data.ssekms_key_id = previous_ssekms_key_id
  raise 'ssekms_key_id data assignment' unless result.ssekms_key_id == previous_ssekms_key_id
  previous_ssekms_encryption_context = result.ssekms_encryption_context
  result.ssekms_encryption_context = nil
  raise 'ssekms_encryption_context assignment' unless result.data[:ssekms_encryption_context].nil?
  result.data.ssekms_encryption_context = previous_ssekms_encryption_context
  raise 'ssekms_encryption_context data assignment' unless result.ssekms_encryption_context == previous_ssekms_encryption_context
  previous_bucket_key_enabled = result.bucket_key_enabled
  result.bucket_key_enabled = nil
  raise 'bucket_key_enabled assignment' unless result.data[:bucket_key_enabled].nil?
  result.data.bucket_key_enabled = previous_bucket_key_enabled
  raise 'bucket_key_enabled data assignment' unless result.bucket_key_enabled == previous_bucket_key_enabled
  previous_request_charged = result.request_charged
  result.request_charged = nil
  raise 'request_charged assignment' unless result.data[:request_charged].nil?
  result.data.request_charged = previous_request_charged
  raise 'request_charged data assignment' unless result.request_charged == previous_request_charged
  [11, result.respond_to?(:size)]
end
observe("copy_object") { check_copy_object }

def check_upload_part
  result = peer_client("surface-upload_part").upload_part({:body => "payload", :bucket => "bucket", :key => "object", :part_number => 1, :upload_id => "sample"})
  previous_server_side_encryption = result.server_side_encryption
  result.server_side_encryption = nil
  raise 'server_side_encryption assignment' unless result.data[:server_side_encryption].nil?
  result.data.server_side_encryption = previous_server_side_encryption
  raise 'server_side_encryption data assignment' unless result.server_side_encryption == previous_server_side_encryption
  previous_etag = result.etag
  result.etag = nil
  raise 'etag assignment' unless result.data[:etag].nil?
  result.data.etag = previous_etag
  raise 'etag data assignment' unless result.etag == previous_etag
  previous_checksum_crc32 = result.checksum_crc32
  result.checksum_crc32 = nil
  raise 'checksum_crc32 assignment' unless result.data[:checksum_crc32].nil?
  result.data.checksum_crc32 = previous_checksum_crc32
  raise 'checksum_crc32 data assignment' unless result.checksum_crc32 == previous_checksum_crc32
  previous_checksum_crc32c = result.checksum_crc32c
  result.checksum_crc32c = nil
  raise 'checksum_crc32c assignment' unless result.data[:checksum_crc32c].nil?
  result.data.checksum_crc32c = previous_checksum_crc32c
  raise 'checksum_crc32c data assignment' unless result.checksum_crc32c == previous_checksum_crc32c
  previous_checksum_crc64nvme = result.checksum_crc64nvme
  result.checksum_crc64nvme = nil
  raise 'checksum_crc64nvme assignment' unless result.data[:checksum_crc64nvme].nil?
  result.data.checksum_crc64nvme = previous_checksum_crc64nvme
  raise 'checksum_crc64nvme data assignment' unless result.checksum_crc64nvme == previous_checksum_crc64nvme
  previous_checksum_sha1 = result.checksum_sha1
  result.checksum_sha1 = nil
  raise 'checksum_sha1 assignment' unless result.data[:checksum_sha1].nil?
  result.data.checksum_sha1 = previous_checksum_sha1
  raise 'checksum_sha1 data assignment' unless result.checksum_sha1 == previous_checksum_sha1
  previous_checksum_sha256 = result.checksum_sha256
  result.checksum_sha256 = nil
  raise 'checksum_sha256 assignment' unless result.data[:checksum_sha256].nil?
  result.data.checksum_sha256 = previous_checksum_sha256
  raise 'checksum_sha256 data assignment' unless result.checksum_sha256 == previous_checksum_sha256
  previous_checksum_sha512 = result.checksum_sha512
  result.checksum_sha512 = nil
  raise 'checksum_sha512 assignment' unless result.data[:checksum_sha512].nil?
  result.data.checksum_sha512 = previous_checksum_sha512
  raise 'checksum_sha512 data assignment' unless result.checksum_sha512 == previous_checksum_sha512
  previous_checksum_md5 = result.checksum_md5
  result.checksum_md5 = nil
  raise 'checksum_md5 assignment' unless result.data[:checksum_md5].nil?
  result.data.checksum_md5 = previous_checksum_md5
  raise 'checksum_md5 data assignment' unless result.checksum_md5 == previous_checksum_md5
  previous_checksum_xxhash64 = result.checksum_xxhash64
  result.checksum_xxhash64 = nil
  raise 'checksum_xxhash64 assignment' unless result.data[:checksum_xxhash64].nil?
  result.data.checksum_xxhash64 = previous_checksum_xxhash64
  raise 'checksum_xxhash64 data assignment' unless result.checksum_xxhash64 == previous_checksum_xxhash64
  previous_checksum_xxhash3 = result.checksum_xxhash3
  result.checksum_xxhash3 = nil
  raise 'checksum_xxhash3 assignment' unless result.data[:checksum_xxhash3].nil?
  result.data.checksum_xxhash3 = previous_checksum_xxhash3
  raise 'checksum_xxhash3 data assignment' unless result.checksum_xxhash3 == previous_checksum_xxhash3
  previous_checksum_xxhash128 = result.checksum_xxhash128
  result.checksum_xxhash128 = nil
  raise 'checksum_xxhash128 assignment' unless result.data[:checksum_xxhash128].nil?
  result.data.checksum_xxhash128 = previous_checksum_xxhash128
  raise 'checksum_xxhash128 data assignment' unless result.checksum_xxhash128 == previous_checksum_xxhash128
  previous_sse_customer_algorithm = result.sse_customer_algorithm
  result.sse_customer_algorithm = nil
  raise 'sse_customer_algorithm assignment' unless result.data[:sse_customer_algorithm].nil?
  result.data.sse_customer_algorithm = previous_sse_customer_algorithm
  raise 'sse_customer_algorithm data assignment' unless result.sse_customer_algorithm == previous_sse_customer_algorithm
  previous_sse_customer_key_md5 = result.sse_customer_key_md5
  result.sse_customer_key_md5 = nil
  raise 'sse_customer_key_md5 assignment' unless result.data[:sse_customer_key_md5].nil?
  result.data.sse_customer_key_md5 = previous_sse_customer_key_md5
  raise 'sse_customer_key_md5 data assignment' unless result.sse_customer_key_md5 == previous_sse_customer_key_md5
  previous_ssekms_key_id = result.ssekms_key_id
  result.ssekms_key_id = nil
  raise 'ssekms_key_id assignment' unless result.data[:ssekms_key_id].nil?
  result.data.ssekms_key_id = previous_ssekms_key_id
  raise 'ssekms_key_id data assignment' unless result.ssekms_key_id == previous_ssekms_key_id
  previous_bucket_key_enabled = result.bucket_key_enabled
  result.bucket_key_enabled = nil
  raise 'bucket_key_enabled assignment' unless result.data[:bucket_key_enabled].nil?
  result.data.bucket_key_enabled = previous_bucket_key_enabled
  raise 'bucket_key_enabled data assignment' unless result.bucket_key_enabled == previous_bucket_key_enabled
  previous_request_charged = result.request_charged
  result.request_charged = nil
  raise 'request_charged assignment' unless result.data[:request_charged].nil?
  result.data.request_charged = previous_request_charged
  raise 'request_charged data assignment' unless result.request_charged == previous_request_charged
  [17, result.respond_to?(:size)]
end
observe("upload_part") { check_upload_part }

def check_put_object_tagging
  result = peer_client("surface-put_object_tagging").put_object_tagging({:bucket => "bucket", :key => "object", :tagging => {:tag_set => [{:key => "color", :value => "blue"}]}})
  previous_version_id = result.version_id
  result.version_id = nil
  raise 'version_id assignment' unless result.data[:version_id].nil?
  result.data.version_id = previous_version_id
  raise 'version_id data assignment' unless result.version_id == previous_version_id
  [1, result.respond_to?(:size)]
end
observe("put_object_tagging") { check_put_object_tagging }
