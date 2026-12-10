require_relative "common"

def check_put_object
  result = peer_client("surface-put_object").put_object({:body => "payload", :bucket => "bucket", :key => "object"})
  previous_expiration = result.expiration
  result.expiration = nil
  raise 'expiration assignment' unless result.data[:expiration].nil?
  result.data.expiration = previous_expiration
  raise 'expiration data assignment' unless result.expiration == previous_expiration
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
  previous_server_side_encryption = result.server_side_encryption
  result.server_side_encryption = nil
  raise 'server_side_encryption assignment' unless result.data[:server_side_encryption].nil?
  result.data.server_side_encryption = previous_server_side_encryption
  raise 'server_side_encryption data assignment' unless result.server_side_encryption == previous_server_side_encryption
  previous_version_id = result.version_id
  result.version_id = nil
  raise 'version_id assignment' unless result.data[:version_id].nil?
  result.data.version_id = previous_version_id
  raise 'version_id data assignment' unless result.version_id == previous_version_id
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
  previous_size = result.size
  result.size = nil
  raise 'size assignment' unless result.data[:size].nil?
  result.data.size = previous_size
  raise 'size data assignment' unless result.size == previous_size
  previous_request_charged = result.request_charged
  result.request_charged = nil
  raise 'request_charged assignment' unless result.data[:request_charged].nil?
  result.data.request_charged = previous_request_charged
  raise 'request_charged data assignment' unless result.request_charged == previous_request_charged
  [22, result.respond_to?(:size)]
end
observe("put_object") { check_put_object }

def check_list_objects_v2
  result = peer_client("surface-list_objects_v2").list_objects_v2({:bucket => "bucket"})
  previous_is_truncated = result.is_truncated
  result.is_truncated = nil
  raise 'is_truncated assignment' unless result.data[:is_truncated].nil?
  result.data.is_truncated = previous_is_truncated
  raise 'is_truncated data assignment' unless result.is_truncated == previous_is_truncated
  previous_contents = result.contents
  result.contents = nil
  raise 'contents assignment' unless result.data[:contents].nil?
  result.data.contents = previous_contents
  raise 'contents data assignment' unless result.contents == previous_contents
  previous_name = result.name
  result.name = nil
  raise 'name assignment' unless result.data[:name].nil?
  result.data.name = previous_name
  raise 'name data assignment' unless result.name == previous_name
  previous_prefix = result.prefix
  result.prefix = nil
  raise 'prefix assignment' unless result.data[:prefix].nil?
  result.data.prefix = previous_prefix
  raise 'prefix data assignment' unless result.prefix == previous_prefix
  previous_delimiter = result.delimiter
  result.delimiter = nil
  raise 'delimiter assignment' unless result.data[:delimiter].nil?
  result.data.delimiter = previous_delimiter
  raise 'delimiter data assignment' unless result.delimiter == previous_delimiter
  previous_max_keys = result.max_keys
  result.max_keys = nil
  raise 'max_keys assignment' unless result.data[:max_keys].nil?
  result.data.max_keys = previous_max_keys
  raise 'max_keys data assignment' unless result.max_keys == previous_max_keys
  previous_common_prefixes = result.common_prefixes
  result.common_prefixes = nil
  raise 'common_prefixes assignment' unless result.data[:common_prefixes].nil?
  result.data.common_prefixes = previous_common_prefixes
  raise 'common_prefixes data assignment' unless result.common_prefixes == previous_common_prefixes
  previous_encoding_type = result.encoding_type
  result.encoding_type = nil
  raise 'encoding_type assignment' unless result.data[:encoding_type].nil?
  result.data.encoding_type = previous_encoding_type
  raise 'encoding_type data assignment' unless result.encoding_type == previous_encoding_type
  previous_key_count = result.key_count
  result.key_count = nil
  raise 'key_count assignment' unless result.data[:key_count].nil?
  result.data.key_count = previous_key_count
  raise 'key_count data assignment' unless result.key_count == previous_key_count
  previous_continuation_token = result.continuation_token
  result.continuation_token = nil
  raise 'continuation_token assignment' unless result.data[:continuation_token].nil?
  result.data.continuation_token = previous_continuation_token
  raise 'continuation_token data assignment' unless result.continuation_token == previous_continuation_token
  previous_next_continuation_token = result.next_continuation_token
  result.next_continuation_token = nil
  raise 'next_continuation_token assignment' unless result.data[:next_continuation_token].nil?
  result.data.next_continuation_token = previous_next_continuation_token
  raise 'next_continuation_token data assignment' unless result.next_continuation_token == previous_next_continuation_token
  previous_start_after = result.start_after
  result.start_after = nil
  raise 'start_after assignment' unless result.data[:start_after].nil?
  result.data.start_after = previous_start_after
  raise 'start_after data assignment' unless result.start_after == previous_start_after
  previous_request_charged = result.request_charged
  result.request_charged = nil
  raise 'request_charged assignment' unless result.data[:request_charged].nil?
  result.data.request_charged = previous_request_charged
  raise 'request_charged data assignment' unless result.request_charged == previous_request_charged
  [13, result.respond_to?(:size)]
end
observe("list_objects_v2") { check_list_objects_v2 }

def check_upload_part_copy
  result = peer_client("surface-upload_part_copy").upload_part_copy({:bucket => "bucket", :copy_source => "bucket/source%20key?versionId=v%2B1", :key => "object", :part_number => 1, :upload_id => "sample"})
  previous_copy_source_version_id = result.copy_source_version_id
  result.copy_source_version_id = nil
  raise 'copy_source_version_id assignment' unless result.data[:copy_source_version_id].nil?
  result.data.copy_source_version_id = previous_copy_source_version_id
  raise 'copy_source_version_id data assignment' unless result.copy_source_version_id == previous_copy_source_version_id
  previous_copy_part_result = result.copy_part_result
  result.copy_part_result = nil
  raise 'copy_part_result assignment' unless result.data[:copy_part_result].nil?
  result.data.copy_part_result = previous_copy_part_result
  raise 'copy_part_result data assignment' unless result.copy_part_result == previous_copy_part_result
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
  [8, result.respond_to?(:size)]
end
observe("upload_part_copy") { check_upload_part_copy }

def check_get_object_tagging
  result = peer_client("surface-get_object_tagging").get_object_tagging({:bucket => "bucket", :key => "object"})
  previous_version_id = result.version_id
  result.version_id = nil
  raise 'version_id assignment' unless result.data[:version_id].nil?
  result.data.version_id = previous_version_id
  raise 'version_id data assignment' unless result.version_id == previous_version_id
  previous_tag_set = result.tag_set
  result.tag_set = nil
  raise 'tag_set assignment' unless result.data[:tag_set].nil?
  result.data.tag_set = previous_tag_set
  raise 'tag_set data assignment' unless result.tag_set == previous_tag_set
  [2, result.respond_to?(:size)]
end
observe("get_object_tagging") { check_get_object_tagging }
