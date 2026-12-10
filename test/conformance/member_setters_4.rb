require_relative "common"

def check_delete_object
  result = peer_client("surface-delete_object").delete_object({:bucket => "bucket", :key => "object"})
  previous_delete_marker = result.delete_marker
  result.delete_marker = nil
  raise 'delete_marker assignment' unless result.data[:delete_marker].nil?
  result.data.delete_marker = previous_delete_marker
  raise 'delete_marker data assignment' unless result.delete_marker == previous_delete_marker
  previous_version_id = result.version_id
  result.version_id = nil
  raise 'version_id assignment' unless result.data[:version_id].nil?
  result.data.version_id = previous_version_id
  raise 'version_id data assignment' unless result.version_id == previous_version_id
  previous_request_charged = result.request_charged
  result.request_charged = nil
  raise 'request_charged assignment' unless result.data[:request_charged].nil?
  result.data.request_charged = previous_request_charged
  raise 'request_charged data assignment' unless result.request_charged == previous_request_charged
  [3, result.respond_to?(:size)]
end
observe("delete_object") { check_delete_object }

def check_list_object_versions
  result = peer_client("surface-list_object_versions").list_object_versions({:bucket => "bucket"})
  previous_is_truncated = result.is_truncated
  result.is_truncated = nil
  raise 'is_truncated assignment' unless result.data[:is_truncated].nil?
  result.data.is_truncated = previous_is_truncated
  raise 'is_truncated data assignment' unless result.is_truncated == previous_is_truncated
  previous_key_marker = result.key_marker
  result.key_marker = nil
  raise 'key_marker assignment' unless result.data[:key_marker].nil?
  result.data.key_marker = previous_key_marker
  raise 'key_marker data assignment' unless result.key_marker == previous_key_marker
  previous_version_id_marker = result.version_id_marker
  result.version_id_marker = nil
  raise 'version_id_marker assignment' unless result.data[:version_id_marker].nil?
  result.data.version_id_marker = previous_version_id_marker
  raise 'version_id_marker data assignment' unless result.version_id_marker == previous_version_id_marker
  previous_next_key_marker = result.next_key_marker
  result.next_key_marker = nil
  raise 'next_key_marker assignment' unless result.data[:next_key_marker].nil?
  result.data.next_key_marker = previous_next_key_marker
  raise 'next_key_marker data assignment' unless result.next_key_marker == previous_next_key_marker
  previous_next_version_id_marker = result.next_version_id_marker
  result.next_version_id_marker = nil
  raise 'next_version_id_marker assignment' unless result.data[:next_version_id_marker].nil?
  result.data.next_version_id_marker = previous_next_version_id_marker
  raise 'next_version_id_marker data assignment' unless result.next_version_id_marker == previous_next_version_id_marker
  previous_versions = result.versions
  result.versions = nil
  raise 'versions assignment' unless result.data[:versions].nil?
  result.data.versions = previous_versions
  raise 'versions data assignment' unless result.versions == previous_versions
  previous_delete_markers = result.delete_markers
  result.delete_markers = nil
  raise 'delete_markers assignment' unless result.data[:delete_markers].nil?
  result.data.delete_markers = previous_delete_markers
  raise 'delete_markers data assignment' unless result.delete_markers == previous_delete_markers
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
  previous_request_charged = result.request_charged
  result.request_charged = nil
  raise 'request_charged assignment' unless result.data[:request_charged].nil?
  result.data.request_charged = previous_request_charged
  raise 'request_charged data assignment' unless result.request_charged == previous_request_charged
  [14, result.respond_to?(:size)]
end
observe("list_object_versions") { check_list_object_versions }

def check_complete_multipart_upload
  result = peer_client("surface-complete_multipart_upload").complete_multipart_upload({:bucket => "bucket", :key => "object", :multipart_upload => {:parts => [{:part_number => 1, :etag => "\"sample\""}]}, :upload_id => "sample"})
  previous_location = result.location
  result.location = nil
  raise 'location assignment' unless result.data[:location].nil?
  result.data.location = previous_location
  raise 'location data assignment' unless result.location == previous_location
  previous_bucket = result.bucket
  result.bucket = nil
  raise 'bucket assignment' unless result.data[:bucket].nil?
  result.data.bucket = previous_bucket
  raise 'bucket data assignment' unless result.bucket == previous_bucket
  previous_key = result.key
  result.key = nil
  raise 'key assignment' unless result.data[:key].nil?
  result.data.key = previous_key
  raise 'key data assignment' unless result.key == previous_key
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
  [21, result.respond_to?(:size)]
end
observe("complete_multipart_upload") { check_complete_multipart_upload }

def check_get_object_attributes
  result = peer_client("surface-get_object_attributes").get_object_attributes({:bucket => "bucket", :key => "object", :object_attributes => ["ObjectSize"]})
  previous_delete_marker = result.delete_marker
  result.delete_marker = nil
  raise 'delete_marker assignment' unless result.data[:delete_marker].nil?
  result.data.delete_marker = previous_delete_marker
  raise 'delete_marker data assignment' unless result.delete_marker == previous_delete_marker
  previous_last_modified = result.last_modified
  result.last_modified = nil
  raise 'last_modified assignment' unless result.data[:last_modified].nil?
  result.data.last_modified = previous_last_modified
  raise 'last_modified data assignment' unless result.last_modified == previous_last_modified
  previous_version_id = result.version_id
  result.version_id = nil
  raise 'version_id assignment' unless result.data[:version_id].nil?
  result.data.version_id = previous_version_id
  raise 'version_id data assignment' unless result.version_id == previous_version_id
  previous_request_charged = result.request_charged
  result.request_charged = nil
  raise 'request_charged assignment' unless result.data[:request_charged].nil?
  result.data.request_charged = previous_request_charged
  raise 'request_charged data assignment' unless result.request_charged == previous_request_charged
  previous_etag = result.etag
  result.etag = nil
  raise 'etag assignment' unless result.data[:etag].nil?
  result.data.etag = previous_etag
  raise 'etag data assignment' unless result.etag == previous_etag
  previous_checksum = result.checksum
  result.checksum = nil
  raise 'checksum assignment' unless result.data[:checksum].nil?
  result.data.checksum = previous_checksum
  raise 'checksum data assignment' unless result.checksum == previous_checksum
  previous_object_parts = result.object_parts
  result.object_parts = nil
  raise 'object_parts assignment' unless result.data[:object_parts].nil?
  result.data.object_parts = previous_object_parts
  raise 'object_parts data assignment' unless result.object_parts == previous_object_parts
  previous_storage_class = result.storage_class
  result.storage_class = nil
  raise 'storage_class assignment' unless result.data[:storage_class].nil?
  result.data.storage_class = previous_storage_class
  raise 'storage_class data assignment' unless result.storage_class == previous_storage_class
  previous_object_size = result.object_size
  result.object_size = nil
  raise 'object_size assignment' unless result.data[:object_size].nil?
  result.data.object_size = previous_object_size
  raise 'object_size data assignment' unless result.object_size == previous_object_size
  [9, result.respond_to?(:size)]
end
observe("get_object_attributes") { check_get_object_attributes }
