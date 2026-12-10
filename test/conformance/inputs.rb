require_relative "common"

base = {:bucket => "bucket", :key => "object"}
c = peer_client("input-head_object--bucket")
observe("head_object.bucket") { c.head_object(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-head_object--if_match")
observe("head_object.if_match") { c.head_object(base.merge(if_match: "\"sample\"")).context.http_response.status_code }
c = peer_client("input-head_object--if_modified_since")
observe("head_object.if_modified_since") { c.head_object(base.merge(if_modified_since: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-head_object--if_none_match")
observe("head_object.if_none_match") { c.head_object(base.merge(if_none_match: "*")).context.http_response.status_code }
c = peer_client("input-head_object--if_unmodified_since")
observe("head_object.if_unmodified_since") { c.head_object(base.merge(if_unmodified_since: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-head_object--key")
observe("head_object.key") { c.head_object(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-head_object--range")
observe("head_object.range") { c.head_object(base.merge(range: "bytes=0-2")).context.http_response.status_code }
c = peer_client("input-head_object--response_cache_control")
observe("head_object.response_cache_control") { c.head_object(base.merge(response_cache_control: "sample")).context.http_response.status_code }
c = peer_client("input-head_object--response_content_disposition")
observe("head_object.response_content_disposition") { c.head_object(base.merge(response_content_disposition: "sample")).context.http_response.status_code }
c = peer_client("input-head_object--response_content_encoding")
observe("head_object.response_content_encoding") { c.head_object(base.merge(response_content_encoding: "sample")).context.http_response.status_code }
c = peer_client("input-head_object--response_content_language")
observe("head_object.response_content_language") { c.head_object(base.merge(response_content_language: "sample")).context.http_response.status_code }
c = peer_client("input-head_object--response_content_type")
observe("head_object.response_content_type") { c.head_object(base.merge(response_content_type: "sample")).context.http_response.status_code }
c = peer_client("input-head_object--response_expires")
observe("head_object.response_expires") { c.head_object(base.merge(response_expires: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-head_object--version_id")
observe("head_object.version_id") { c.head_object(base.merge(version_id: "null")).context.http_response.status_code }
c = peer_client("input-head_object--sse_customer_algorithm")
observe("head_object.sse_customer_algorithm") { c.head_object(base.merge(sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-head_object--sse_customer_key")
observe("head_object.sse_customer_key") { c.head_object(base.merge(sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-head_object--sse_customer_key_md5")
observe("head_object.sse_customer_key_md5") { c.head_object(base.merge(sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-head_object--request_payer")
observe("head_object.request_payer") { c.head_object(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-head_object--part_number")
observe("head_object.part_number") { c.head_object(base.merge(part_number: 1)).context.http_response.status_code }
c = peer_client("input-head_object--expected_bucket_owner")
observe("head_object.expected_bucket_owner") { c.head_object(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-head_object--checksum_mode")
observe("head_object.checksum_mode") { c.head_object(base.merge(checksum_mode: "ENABLED")).context.http_response.status_code }

base = {:bucket => "bucket", :key => "object"}
c = peer_client("input-get_object--bucket")
observe("get_object.bucket") { c.get_object(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-get_object--if_match")
observe("get_object.if_match") { c.get_object(base.merge(if_match: "\"sample\"")).context.http_response.status_code }
c = peer_client("input-get_object--if_modified_since")
observe("get_object.if_modified_since") { c.get_object(base.merge(if_modified_since: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-get_object--if_none_match")
observe("get_object.if_none_match") { c.get_object(base.merge(if_none_match: "*")).context.http_response.status_code }
c = peer_client("input-get_object--if_unmodified_since")
observe("get_object.if_unmodified_since") { c.get_object(base.merge(if_unmodified_since: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-get_object--key")
observe("get_object.key") { c.get_object(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-get_object--range")
observe("get_object.range") { c.get_object(base.merge(range: "bytes=0-2")).context.http_response.status_code }
c = peer_client("input-get_object--response_cache_control")
observe("get_object.response_cache_control") { c.get_object(base.merge(response_cache_control: "sample")).context.http_response.status_code }
c = peer_client("input-get_object--response_content_disposition")
observe("get_object.response_content_disposition") { c.get_object(base.merge(response_content_disposition: "sample")).context.http_response.status_code }
c = peer_client("input-get_object--response_content_encoding")
observe("get_object.response_content_encoding") { c.get_object(base.merge(response_content_encoding: "sample")).context.http_response.status_code }
c = peer_client("input-get_object--response_content_language")
observe("get_object.response_content_language") { c.get_object(base.merge(response_content_language: "sample")).context.http_response.status_code }
c = peer_client("input-get_object--response_content_type")
observe("get_object.response_content_type") { c.get_object(base.merge(response_content_type: "sample")).context.http_response.status_code }
c = peer_client("input-get_object--response_expires")
observe("get_object.response_expires") { c.get_object(base.merge(response_expires: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-get_object--version_id")
observe("get_object.version_id") { c.get_object(base.merge(version_id: "null")).context.http_response.status_code }
c = peer_client("input-get_object--sse_customer_algorithm")
observe("get_object.sse_customer_algorithm") { c.get_object(base.merge(sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-get_object--sse_customer_key")
observe("get_object.sse_customer_key") { c.get_object(base.merge(sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-get_object--sse_customer_key_md5")
observe("get_object.sse_customer_key_md5") { c.get_object(base.merge(sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-get_object--request_payer")
observe("get_object.request_payer") { c.get_object(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-get_object--part_number")
observe("get_object.part_number") { c.get_object(base.merge(part_number: 1)).context.http_response.status_code }
c = peer_client("input-get_object--expected_bucket_owner")
observe("get_object.expected_bucket_owner") { c.get_object(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-get_object--checksum_mode")
observe("get_object.checksum_mode") { c.get_object(base.merge(checksum_mode: "ENABLED")).context.http_response.status_code }

base = {:body => "payload", :bucket => "bucket", :key => "object"}
c = peer_client("input-put_object--acl")
observe("put_object.acl") { c.put_object(base.merge(acl: "private")).context.http_response.status_code }
c = peer_client("input-put_object--body")
observe("put_object.body") { c.put_object(base.merge(body: "payload")).context.http_response.status_code }
c = peer_client("input-put_object--bucket")
observe("put_object.bucket") { c.put_object(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-put_object--cache_control")
observe("put_object.cache_control") { c.put_object(base.merge(cache_control: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--content_disposition")
observe("put_object.content_disposition") { c.put_object(base.merge(content_disposition: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--content_encoding")
observe("put_object.content_encoding") { c.put_object(base.merge(content_encoding: "identity")).context.http_response.status_code }
c = peer_client("input-put_object--content_language")
observe("put_object.content_language") { c.put_object(base.merge(content_language: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--content_length")
observe("put_object.content_length") { c.put_object(base.merge(content_length: 7)).context.http_response.status_code }
c = peer_client("input-put_object--content_md5")
observe("put_object.content_md5") { c.put_object(base.merge(content_md5: "Mhw89IbtUJFk7eweGYH+yA==")).context.http_response.status_code }
c = peer_client("input-put_object--content_type")
observe("put_object.content_type") { c.put_object(base.merge(content_type: "application/octet-stream")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_algorithm")
observe("put_object.checksum_algorithm") { c.put_object(base.merge(checksum_algorithm: "SHA256")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_crc32")
observe("put_object.checksum_crc32") { c.put_object(base.merge(checksum_crc32: "AQID")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_crc32c")
observe("put_object.checksum_crc32c") { c.put_object(base.merge(checksum_crc32c: "AQID")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_crc64nvme")
observe("put_object.checksum_crc64nvme") { c.put_object(base.merge(checksum_crc64nvme: "AQID")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_sha1")
observe("put_object.checksum_sha1") { c.put_object(base.merge(checksum_sha1: "AQID")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_sha256")
observe("put_object.checksum_sha256") { c.put_object(base.merge(checksum_sha256: "I59Z7VXnN8dxR89VrQwbAwttfudIp0JpUvm4UtWpNeU=")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_sha512")
observe("put_object.checksum_sha512") { c.put_object(base.merge(checksum_sha512: "AQID")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_md5")
observe("put_object.checksum_md5") { c.put_object(base.merge(checksum_md5: "AQID")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_xxhash64")
observe("put_object.checksum_xxhash64") { c.put_object(base.merge(checksum_xxhash64: "AQID")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_xxhash3")
observe("put_object.checksum_xxhash3") { c.put_object(base.merge(checksum_xxhash3: "AQID")).context.http_response.status_code }
c = peer_client("input-put_object--checksum_xxhash128")
observe("put_object.checksum_xxhash128") { c.put_object(base.merge(checksum_xxhash128: "AQID")).context.http_response.status_code }
c = peer_client("input-put_object--expires")
observe("put_object.expires") { c.put_object(base.merge(expires: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-put_object--if_match")
observe("put_object.if_match") { c.put_object(base.merge(if_match: "\"sample\"")).context.http_response.status_code }
c = peer_client("input-put_object--if_none_match")
observe("put_object.if_none_match") { c.put_object(base.merge(if_none_match: "*")).context.http_response.status_code }
c = peer_client("input-put_object--grant_full_control")
observe("put_object.grant_full_control") { c.put_object(base.merge(grant_full_control: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--grant_read")
observe("put_object.grant_read") { c.put_object(base.merge(grant_read: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--grant_read_acp")
observe("put_object.grant_read_acp") { c.put_object(base.merge(grant_read_acp: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--grant_write_acp")
observe("put_object.grant_write_acp") { c.put_object(base.merge(grant_write_acp: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--key")
observe("put_object.key") { c.put_object(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-put_object--write_offset_bytes")
observe("put_object.write_offset_bytes") { c.put_object(base.merge(write_offset_bytes: 7)).context.http_response.status_code }
c = peer_client("input-put_object--metadata")
observe("put_object.metadata") { c.put_object(base.merge(metadata: {"tone" => "blue"})).context.http_response.status_code }
c = peer_client("input-put_object--server_side_encryption")
observe("put_object.server_side_encryption") { c.put_object(base.merge(server_side_encryption: "AES256")).context.http_response.status_code }
c = peer_client("input-put_object--storage_class")
observe("put_object.storage_class") { c.put_object(base.merge(storage_class: "STANDARD")).context.http_response.status_code }
c = peer_client("input-put_object--website_redirect_location")
observe("put_object.website_redirect_location") { c.put_object(base.merge(website_redirect_location: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--sse_customer_algorithm")
observe("put_object.sse_customer_algorithm") { c.put_object(base.merge(sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-put_object--sse_customer_key")
observe("put_object.sse_customer_key") { c.put_object(base.merge(sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-put_object--sse_customer_key_md5")
observe("put_object.sse_customer_key_md5") { c.put_object(base.merge(sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--ssekms_key_id")
observe("put_object.ssekms_key_id") { c.put_object(base.merge(ssekms_key_id: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--ssekms_encryption_context")
observe("put_object.ssekms_encryption_context") { c.put_object(base.merge(ssekms_encryption_context: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--bucket_key_enabled")
observe("put_object.bucket_key_enabled") { c.put_object(base.merge(bucket_key_enabled: true)).context.http_response.status_code }
c = peer_client("input-put_object--request_payer")
observe("put_object.request_payer") { c.put_object(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-put_object--tagging")
observe("put_object.tagging") { c.put_object(base.merge(tagging: "color=blue")).context.http_response.status_code }
c = peer_client("input-put_object--object_lock_mode")
observe("put_object.object_lock_mode") { c.put_object(base.merge(object_lock_mode: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--object_lock_retain_until_date")
observe("put_object.object_lock_retain_until_date") { c.put_object(base.merge(object_lock_retain_until_date: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-put_object--object_lock_legal_hold_status")
observe("put_object.object_lock_legal_hold_status") { c.put_object(base.merge(object_lock_legal_hold_status: "sample")).context.http_response.status_code }
c = peer_client("input-put_object--expected_bucket_owner")
observe("put_object.expected_bucket_owner") { c.put_object(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }

base = {:bucket => "bucket", :key => "object"}
c = peer_client("input-delete_object--bucket")
observe("delete_object.bucket") { c.delete_object(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-delete_object--key")
observe("delete_object.key") { c.delete_object(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-delete_object--mfa")
observe("delete_object.mfa") { c.delete_object(base.merge(mfa: "sample")).context.http_response.status_code }
c = peer_client("input-delete_object--version_id")
observe("delete_object.version_id") { c.delete_object(base.merge(version_id: "null")).context.http_response.status_code }
c = peer_client("input-delete_object--request_payer")
observe("delete_object.request_payer") { c.delete_object(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-delete_object--bypass_governance_retention")
observe("delete_object.bypass_governance_retention") { c.delete_object(base.merge(bypass_governance_retention: true)).context.http_response.status_code }
c = peer_client("input-delete_object--expected_bucket_owner")
observe("delete_object.expected_bucket_owner") { c.delete_object(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-delete_object--if_match")
observe("delete_object.if_match") { c.delete_object(base.merge(if_match: "\"sample\"")).context.http_response.status_code }
c = peer_client("input-delete_object--if_match_last_modified_time")
observe("delete_object.if_match_last_modified_time") { c.delete_object(base.merge(if_match_last_modified_time: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-delete_object--if_match_size")
observe("delete_object.if_match_size") { c.delete_object(base.merge(if_match_size: 7)).context.http_response.status_code }

base = {:bucket => "bucket", :delete => {:objects => [{:key => "object"}], :quiet => false}}
c = peer_client("input-delete_objects--bucket")
observe("delete_objects.bucket") { c.delete_objects(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-delete_objects--delete")
observe("delete_objects.delete") { c.delete_objects(base.merge(delete: {:objects => [{:key => "object"}], :quiet => false})).context.http_response.status_code }
c = peer_client("input-delete_objects--mfa")
observe("delete_objects.mfa") { c.delete_objects(base.merge(mfa: "sample")).context.http_response.status_code }
c = peer_client("input-delete_objects--request_payer")
observe("delete_objects.request_payer") { c.delete_objects(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-delete_objects--bypass_governance_retention")
observe("delete_objects.bypass_governance_retention") { c.delete_objects(base.merge(bypass_governance_retention: true)).context.http_response.status_code }
c = peer_client("input-delete_objects--expected_bucket_owner")
observe("delete_objects.expected_bucket_owner") { c.delete_objects(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-delete_objects--checksum_algorithm")
observe("delete_objects.checksum_algorithm") { c.delete_objects(base.merge(checksum_algorithm: "SHA256")).context.http_response.status_code }

base = {:bucket => "bucket", :copy_source => "bucket/source%20key?versionId=v%2B1", :key => "object"}
c = peer_client("input-copy_object--acl")
observe("copy_object.acl") { c.copy_object(base.merge(acl: "private")).context.http_response.status_code }
c = peer_client("input-copy_object--bucket")
observe("copy_object.bucket") { c.copy_object(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-copy_object--cache_control")
observe("copy_object.cache_control") { c.copy_object(base.merge(cache_control: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--checksum_algorithm")
observe("copy_object.checksum_algorithm") { c.copy_object(base.merge(checksum_algorithm: "SHA256")).context.http_response.status_code }
c = peer_client("input-copy_object--content_disposition")
observe("copy_object.content_disposition") { c.copy_object(base.merge(content_disposition: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--content_encoding")
observe("copy_object.content_encoding") { c.copy_object(base.merge(content_encoding: "identity")).context.http_response.status_code }
c = peer_client("input-copy_object--content_language")
observe("copy_object.content_language") { c.copy_object(base.merge(content_language: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--content_type")
observe("copy_object.content_type") { c.copy_object(base.merge(content_type: "application/octet-stream")).context.http_response.status_code }
c = peer_client("input-copy_object--copy_source")
observe("copy_object.copy_source") { c.copy_object(base.merge(copy_source: "bucket/source%20key?versionId=v%2B1")).context.http_response.status_code }
c = peer_client("input-copy_object--copy_source_if_match")
observe("copy_object.copy_source_if_match") { c.copy_object(base.merge(copy_source_if_match: "\"sample\"")).context.http_response.status_code }
c = peer_client("input-copy_object--copy_source_if_modified_since")
observe("copy_object.copy_source_if_modified_since") { c.copy_object(base.merge(copy_source_if_modified_since: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-copy_object--copy_source_if_none_match")
observe("copy_object.copy_source_if_none_match") { c.copy_object(base.merge(copy_source_if_none_match: "*")).context.http_response.status_code }
c = peer_client("input-copy_object--copy_source_if_unmodified_since")
observe("copy_object.copy_source_if_unmodified_since") { c.copy_object(base.merge(copy_source_if_unmodified_since: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-copy_object--expires")
observe("copy_object.expires") { c.copy_object(base.merge(expires: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-copy_object--grant_full_control")
observe("copy_object.grant_full_control") { c.copy_object(base.merge(grant_full_control: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--grant_read")
observe("copy_object.grant_read") { c.copy_object(base.merge(grant_read: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--grant_read_acp")
observe("copy_object.grant_read_acp") { c.copy_object(base.merge(grant_read_acp: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--grant_write_acp")
observe("copy_object.grant_write_acp") { c.copy_object(base.merge(grant_write_acp: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--if_match")
observe("copy_object.if_match") { c.copy_object(base.merge(if_match: "\"sample\"")).context.http_response.status_code }
c = peer_client("input-copy_object--if_none_match")
observe("copy_object.if_none_match") { c.copy_object(base.merge(if_none_match: "*")).context.http_response.status_code }
c = peer_client("input-copy_object--key")
observe("copy_object.key") { c.copy_object(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-copy_object--metadata")
observe("copy_object.metadata") { c.copy_object(base.merge(metadata: {"tone" => "blue"})).context.http_response.status_code }
c = peer_client("input-copy_object--metadata_directive")
observe("copy_object.metadata_directive") { c.copy_object(base.merge(metadata_directive: "REPLACE")).context.http_response.status_code }
c = peer_client("input-copy_object--tagging_directive")
observe("copy_object.tagging_directive") { c.copy_object(base.merge(tagging_directive: "REPLACE")).context.http_response.status_code }
c = peer_client("input-copy_object--annotation_directive")
observe("copy_object.annotation_directive") { c.copy_object(base.merge(annotation_directive: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--server_side_encryption")
observe("copy_object.server_side_encryption") { c.copy_object(base.merge(server_side_encryption: "AES256")).context.http_response.status_code }
c = peer_client("input-copy_object--storage_class")
observe("copy_object.storage_class") { c.copy_object(base.merge(storage_class: "STANDARD")).context.http_response.status_code }
c = peer_client("input-copy_object--website_redirect_location")
observe("copy_object.website_redirect_location") { c.copy_object(base.merge(website_redirect_location: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--sse_customer_algorithm")
observe("copy_object.sse_customer_algorithm") { c.copy_object(base.merge(sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-copy_object--sse_customer_key")
observe("copy_object.sse_customer_key") { c.copy_object(base.merge(sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-copy_object--sse_customer_key_md5")
observe("copy_object.sse_customer_key_md5") { c.copy_object(base.merge(sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--ssekms_key_id")
observe("copy_object.ssekms_key_id") { c.copy_object(base.merge(ssekms_key_id: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--ssekms_encryption_context")
observe("copy_object.ssekms_encryption_context") { c.copy_object(base.merge(ssekms_encryption_context: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--bucket_key_enabled")
observe("copy_object.bucket_key_enabled") { c.copy_object(base.merge(bucket_key_enabled: true)).context.http_response.status_code }
c = peer_client("input-copy_object--copy_source_sse_customer_algorithm")
observe("copy_object.copy_source_sse_customer_algorithm") { c.copy_object(base.merge(copy_source_sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-copy_object--copy_source_sse_customer_key")
observe("copy_object.copy_source_sse_customer_key") { c.copy_object(base.merge(copy_source_sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-copy_object--copy_source_sse_customer_key_md5")
observe("copy_object.copy_source_sse_customer_key_md5") { c.copy_object(base.merge(copy_source_sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--request_payer")
observe("copy_object.request_payer") { c.copy_object(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-copy_object--tagging")
observe("copy_object.tagging") { c.copy_object(base.merge(tagging: "color=blue")).context.http_response.status_code }
c = peer_client("input-copy_object--object_lock_mode")
observe("copy_object.object_lock_mode") { c.copy_object(base.merge(object_lock_mode: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--object_lock_retain_until_date")
observe("copy_object.object_lock_retain_until_date") { c.copy_object(base.merge(object_lock_retain_until_date: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-copy_object--object_lock_legal_hold_status")
observe("copy_object.object_lock_legal_hold_status") { c.copy_object(base.merge(object_lock_legal_hold_status: "sample")).context.http_response.status_code }
c = peer_client("input-copy_object--expected_bucket_owner")
observe("copy_object.expected_bucket_owner") { c.copy_object(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-copy_object--expected_source_bucket_owner")
observe("copy_object.expected_source_bucket_owner") { c.copy_object(base.merge(expected_source_bucket_owner: "000000000000")).context.http_response.status_code }

base = {:bucket => "bucket"}
c = peer_client("input-list_objects_v2--bucket")
observe("list_objects_v2.bucket") { c.list_objects_v2(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-list_objects_v2--delimiter")
observe("list_objects_v2.delimiter") { c.list_objects_v2(base.merge(delimiter: "sample")).context.http_response.status_code }
c = peer_client("input-list_objects_v2--encoding_type")
observe("list_objects_v2.encoding_type") { c.list_objects_v2(base.merge(encoding_type: "url")).context.http_response.status_code }
c = peer_client("input-list_objects_v2--max_keys")
observe("list_objects_v2.max_keys") { c.list_objects_v2(base.merge(max_keys: 7)).context.http_response.status_code }
c = peer_client("input-list_objects_v2--prefix")
observe("list_objects_v2.prefix") { c.list_objects_v2(base.merge(prefix: "sample")).context.http_response.status_code }
c = peer_client("input-list_objects_v2--continuation_token")
observe("list_objects_v2.continuation_token") { c.list_objects_v2(base.merge(continuation_token: "sample")).context.http_response.status_code }
c = peer_client("input-list_objects_v2--fetch_owner")
observe("list_objects_v2.fetch_owner") { c.list_objects_v2(base.merge(fetch_owner: true)).context.http_response.status_code }
c = peer_client("input-list_objects_v2--start_after")
observe("list_objects_v2.start_after") { c.list_objects_v2(base.merge(start_after: "sample")).context.http_response.status_code }
c = peer_client("input-list_objects_v2--request_payer")
observe("list_objects_v2.request_payer") { c.list_objects_v2(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-list_objects_v2--expected_bucket_owner")
observe("list_objects_v2.expected_bucket_owner") { c.list_objects_v2(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-list_objects_v2--optional_object_attributes")
observe("list_objects_v2.optional_object_attributes") { c.list_objects_v2(base.merge(optional_object_attributes: ["sample"])).context.http_response.status_code }

base = {:bucket => "bucket"}
c = peer_client("input-list_object_versions--bucket")
observe("list_object_versions.bucket") { c.list_object_versions(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-list_object_versions--delimiter")
observe("list_object_versions.delimiter") { c.list_object_versions(base.merge(delimiter: "sample")).context.http_response.status_code }
c = peer_client("input-list_object_versions--encoding_type")
observe("list_object_versions.encoding_type") { c.list_object_versions(base.merge(encoding_type: "url")).context.http_response.status_code }
c = peer_client("input-list_object_versions--key_marker")
observe("list_object_versions.key_marker") { c.list_object_versions(base.merge(key_marker: "sample")).context.http_response.status_code }
c = peer_client("input-list_object_versions--max_keys")
observe("list_object_versions.max_keys") { c.list_object_versions(base.merge(max_keys: 7)).context.http_response.status_code }
c = peer_client("input-list_object_versions--prefix")
observe("list_object_versions.prefix") { c.list_object_versions(base.merge(prefix: "sample")).context.http_response.status_code }
c = peer_client("input-list_object_versions--version_id_marker")
observe("list_object_versions.version_id_marker") { c.list_object_versions(base.merge(version_id_marker: "sample")).context.http_response.status_code }
c = peer_client("input-list_object_versions--expected_bucket_owner")
observe("list_object_versions.expected_bucket_owner") { c.list_object_versions(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-list_object_versions--request_payer")
observe("list_object_versions.request_payer") { c.list_object_versions(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-list_object_versions--optional_object_attributes")
observe("list_object_versions.optional_object_attributes") { c.list_object_versions(base.merge(optional_object_attributes: ["sample"])).context.http_response.status_code }

base = {:bucket => "bucket", :key => "object"}
c = peer_client("input-create_multipart_upload--acl")
observe("create_multipart_upload.acl") { c.create_multipart_upload(base.merge(acl: "private")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--bucket")
observe("create_multipart_upload.bucket") { c.create_multipart_upload(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--cache_control")
observe("create_multipart_upload.cache_control") { c.create_multipart_upload(base.merge(cache_control: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--content_disposition")
observe("create_multipart_upload.content_disposition") { c.create_multipart_upload(base.merge(content_disposition: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--content_encoding")
observe("create_multipart_upload.content_encoding") { c.create_multipart_upload(base.merge(content_encoding: "identity")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--content_language")
observe("create_multipart_upload.content_language") { c.create_multipart_upload(base.merge(content_language: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--content_type")
observe("create_multipart_upload.content_type") { c.create_multipart_upload(base.merge(content_type: "application/octet-stream")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--expires")
observe("create_multipart_upload.expires") { c.create_multipart_upload(base.merge(expires: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--grant_full_control")
observe("create_multipart_upload.grant_full_control") { c.create_multipart_upload(base.merge(grant_full_control: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--grant_read")
observe("create_multipart_upload.grant_read") { c.create_multipart_upload(base.merge(grant_read: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--grant_read_acp")
observe("create_multipart_upload.grant_read_acp") { c.create_multipart_upload(base.merge(grant_read_acp: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--grant_write_acp")
observe("create_multipart_upload.grant_write_acp") { c.create_multipart_upload(base.merge(grant_write_acp: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--key")
observe("create_multipart_upload.key") { c.create_multipart_upload(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--metadata")
observe("create_multipart_upload.metadata") { c.create_multipart_upload(base.merge(metadata: {"tone" => "blue"})).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--server_side_encryption")
observe("create_multipart_upload.server_side_encryption") { c.create_multipart_upload(base.merge(server_side_encryption: "AES256")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--storage_class")
observe("create_multipart_upload.storage_class") { c.create_multipart_upload(base.merge(storage_class: "STANDARD")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--website_redirect_location")
observe("create_multipart_upload.website_redirect_location") { c.create_multipart_upload(base.merge(website_redirect_location: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--sse_customer_algorithm")
observe("create_multipart_upload.sse_customer_algorithm") { c.create_multipart_upload(base.merge(sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--sse_customer_key")
observe("create_multipart_upload.sse_customer_key") { c.create_multipart_upload(base.merge(sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--sse_customer_key_md5")
observe("create_multipart_upload.sse_customer_key_md5") { c.create_multipart_upload(base.merge(sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--ssekms_key_id")
observe("create_multipart_upload.ssekms_key_id") { c.create_multipart_upload(base.merge(ssekms_key_id: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--ssekms_encryption_context")
observe("create_multipart_upload.ssekms_encryption_context") { c.create_multipart_upload(base.merge(ssekms_encryption_context: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--bucket_key_enabled")
observe("create_multipart_upload.bucket_key_enabled") { c.create_multipart_upload(base.merge(bucket_key_enabled: true)).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--request_payer")
observe("create_multipart_upload.request_payer") { c.create_multipart_upload(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--tagging")
observe("create_multipart_upload.tagging") { c.create_multipart_upload(base.merge(tagging: "color=blue")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--object_lock_mode")
observe("create_multipart_upload.object_lock_mode") { c.create_multipart_upload(base.merge(object_lock_mode: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--object_lock_retain_until_date")
observe("create_multipart_upload.object_lock_retain_until_date") { c.create_multipart_upload(base.merge(object_lock_retain_until_date: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--object_lock_legal_hold_status")
observe("create_multipart_upload.object_lock_legal_hold_status") { c.create_multipart_upload(base.merge(object_lock_legal_hold_status: "sample")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--expected_bucket_owner")
observe("create_multipart_upload.expected_bucket_owner") { c.create_multipart_upload(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--checksum_algorithm")
observe("create_multipart_upload.checksum_algorithm") { c.create_multipart_upload(base.merge(checksum_algorithm: "SHA256")).context.http_response.status_code }
c = peer_client("input-create_multipart_upload--checksum_type")
observe("create_multipart_upload.checksum_type") { c.create_multipart_upload(base.merge(checksum_type: "COMPOSITE")).context.http_response.status_code }

base = {:body => "payload", :bucket => "bucket", :key => "object", :part_number => 1, :upload_id => "sample"}
c = peer_client("input-upload_part--body")
observe("upload_part.body") { c.upload_part(base.merge(body: "payload")).context.http_response.status_code }
c = peer_client("input-upload_part--bucket")
observe("upload_part.bucket") { c.upload_part(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-upload_part--content_length")
observe("upload_part.content_length") { c.upload_part(base.merge(content_length: 7)).context.http_response.status_code }
c = peer_client("input-upload_part--content_md5")
observe("upload_part.content_md5") { c.upload_part(base.merge(content_md5: "Mhw89IbtUJFk7eweGYH+yA==")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_algorithm")
observe("upload_part.checksum_algorithm") { c.upload_part(base.merge(checksum_algorithm: "SHA256")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_crc32")
observe("upload_part.checksum_crc32") { c.upload_part(base.merge(checksum_crc32: "AQID")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_crc32c")
observe("upload_part.checksum_crc32c") { c.upload_part(base.merge(checksum_crc32c: "AQID")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_crc64nvme")
observe("upload_part.checksum_crc64nvme") { c.upload_part(base.merge(checksum_crc64nvme: "AQID")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_sha1")
observe("upload_part.checksum_sha1") { c.upload_part(base.merge(checksum_sha1: "AQID")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_sha256")
observe("upload_part.checksum_sha256") { c.upload_part(base.merge(checksum_sha256: "I59Z7VXnN8dxR89VrQwbAwttfudIp0JpUvm4UtWpNeU=")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_sha512")
observe("upload_part.checksum_sha512") { c.upload_part(base.merge(checksum_sha512: "AQID")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_md5")
observe("upload_part.checksum_md5") { c.upload_part(base.merge(checksum_md5: "AQID")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_xxhash64")
observe("upload_part.checksum_xxhash64") { c.upload_part(base.merge(checksum_xxhash64: "AQID")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_xxhash3")
observe("upload_part.checksum_xxhash3") { c.upload_part(base.merge(checksum_xxhash3: "AQID")).context.http_response.status_code }
c = peer_client("input-upload_part--checksum_xxhash128")
observe("upload_part.checksum_xxhash128") { c.upload_part(base.merge(checksum_xxhash128: "AQID")).context.http_response.status_code }
c = peer_client("input-upload_part--key")
observe("upload_part.key") { c.upload_part(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-upload_part--part_number")
observe("upload_part.part_number") { c.upload_part(base.merge(part_number: 1)).context.http_response.status_code }
c = peer_client("input-upload_part--upload_id")
observe("upload_part.upload_id") { c.upload_part(base.merge(upload_id: "sample")).context.http_response.status_code }
c = peer_client("input-upload_part--sse_customer_algorithm")
observe("upload_part.sse_customer_algorithm") { c.upload_part(base.merge(sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-upload_part--sse_customer_key")
observe("upload_part.sse_customer_key") { c.upload_part(base.merge(sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-upload_part--sse_customer_key_md5")
observe("upload_part.sse_customer_key_md5") { c.upload_part(base.merge(sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-upload_part--request_payer")
observe("upload_part.request_payer") { c.upload_part(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-upload_part--expected_bucket_owner")
observe("upload_part.expected_bucket_owner") { c.upload_part(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }

base = {:bucket => "bucket", :copy_source => "bucket/source%20key?versionId=v%2B1", :key => "object", :part_number => 1, :upload_id => "sample"}
c = peer_client("input-upload_part_copy--bucket")
observe("upload_part_copy.bucket") { c.upload_part_copy(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--copy_source")
observe("upload_part_copy.copy_source") { c.upload_part_copy(base.merge(copy_source: "bucket/source%20key?versionId=v%2B1")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--copy_source_if_match")
observe("upload_part_copy.copy_source_if_match") { c.upload_part_copy(base.merge(copy_source_if_match: "\"sample\"")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--copy_source_if_modified_since")
observe("upload_part_copy.copy_source_if_modified_since") { c.upload_part_copy(base.merge(copy_source_if_modified_since: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-upload_part_copy--copy_source_if_none_match")
observe("upload_part_copy.copy_source_if_none_match") { c.upload_part_copy(base.merge(copy_source_if_none_match: "*")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--copy_source_if_unmodified_since")
observe("upload_part_copy.copy_source_if_unmodified_since") { c.upload_part_copy(base.merge(copy_source_if_unmodified_since: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }
c = peer_client("input-upload_part_copy--copy_source_range")
observe("upload_part_copy.copy_source_range") { c.upload_part_copy(base.merge(copy_source_range: "bytes=0-2")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--key")
observe("upload_part_copy.key") { c.upload_part_copy(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--part_number")
observe("upload_part_copy.part_number") { c.upload_part_copy(base.merge(part_number: 1)).context.http_response.status_code }
c = peer_client("input-upload_part_copy--upload_id")
observe("upload_part_copy.upload_id") { c.upload_part_copy(base.merge(upload_id: "sample")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--sse_customer_algorithm")
observe("upload_part_copy.sse_customer_algorithm") { c.upload_part_copy(base.merge(sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--sse_customer_key")
observe("upload_part_copy.sse_customer_key") { c.upload_part_copy(base.merge(sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--sse_customer_key_md5")
observe("upload_part_copy.sse_customer_key_md5") { c.upload_part_copy(base.merge(sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--copy_source_sse_customer_algorithm")
observe("upload_part_copy.copy_source_sse_customer_algorithm") { c.upload_part_copy(base.merge(copy_source_sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--copy_source_sse_customer_key")
observe("upload_part_copy.copy_source_sse_customer_key") { c.upload_part_copy(base.merge(copy_source_sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--copy_source_sse_customer_key_md5")
observe("upload_part_copy.copy_source_sse_customer_key_md5") { c.upload_part_copy(base.merge(copy_source_sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--request_payer")
observe("upload_part_copy.request_payer") { c.upload_part_copy(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--expected_bucket_owner")
observe("upload_part_copy.expected_bucket_owner") { c.upload_part_copy(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-upload_part_copy--expected_source_bucket_owner")
observe("upload_part_copy.expected_source_bucket_owner") { c.upload_part_copy(base.merge(expected_source_bucket_owner: "000000000000")).context.http_response.status_code }

base = {:bucket => "bucket", :key => "object", :multipart_upload => {:parts => [{:part_number => 1, :etag => "\"sample\""}]}, :upload_id => "sample"}
c = peer_client("input-complete_multipart_upload--bucket")
observe("complete_multipart_upload.bucket") { c.complete_multipart_upload(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--key")
observe("complete_multipart_upload.key") { c.complete_multipart_upload(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--multipart_upload")
observe("complete_multipart_upload.multipart_upload") { c.complete_multipart_upload(base.merge(multipart_upload: {:parts => [{:part_number => 1, :etag => "\"sample\""}]})).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--upload_id")
observe("complete_multipart_upload.upload_id") { c.complete_multipart_upload(base.merge(upload_id: "sample")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_crc32")
observe("complete_multipart_upload.checksum_crc32") { c.complete_multipart_upload(base.merge(checksum_crc32: "AQID")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_crc32c")
observe("complete_multipart_upload.checksum_crc32c") { c.complete_multipart_upload(base.merge(checksum_crc32c: "AQID")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_crc64nvme")
observe("complete_multipart_upload.checksum_crc64nvme") { c.complete_multipart_upload(base.merge(checksum_crc64nvme: "AQID")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_sha1")
observe("complete_multipart_upload.checksum_sha1") { c.complete_multipart_upload(base.merge(checksum_sha1: "AQID")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_sha256")
observe("complete_multipart_upload.checksum_sha256") { c.complete_multipart_upload(base.merge(checksum_sha256: "I59Z7VXnN8dxR89VrQwbAwttfudIp0JpUvm4UtWpNeU=")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_sha512")
observe("complete_multipart_upload.checksum_sha512") { c.complete_multipart_upload(base.merge(checksum_sha512: "AQID")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_md5")
observe("complete_multipart_upload.checksum_md5") { c.complete_multipart_upload(base.merge(checksum_md5: "AQID")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_xxhash64")
observe("complete_multipart_upload.checksum_xxhash64") { c.complete_multipart_upload(base.merge(checksum_xxhash64: "AQID")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_xxhash3")
observe("complete_multipart_upload.checksum_xxhash3") { c.complete_multipart_upload(base.merge(checksum_xxhash3: "AQID")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_xxhash128")
observe("complete_multipart_upload.checksum_xxhash128") { c.complete_multipart_upload(base.merge(checksum_xxhash128: "AQID")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--checksum_type")
observe("complete_multipart_upload.checksum_type") { c.complete_multipart_upload(base.merge(checksum_type: "COMPOSITE")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--mpu_object_size")
observe("complete_multipart_upload.mpu_object_size") { c.complete_multipart_upload(base.merge(mpu_object_size: 7)).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--request_payer")
observe("complete_multipart_upload.request_payer") { c.complete_multipart_upload(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--expected_bucket_owner")
observe("complete_multipart_upload.expected_bucket_owner") { c.complete_multipart_upload(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--if_match")
observe("complete_multipart_upload.if_match") { c.complete_multipart_upload(base.merge(if_match: "\"sample\"")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--if_none_match")
observe("complete_multipart_upload.if_none_match") { c.complete_multipart_upload(base.merge(if_none_match: "*")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--sse_customer_algorithm")
observe("complete_multipart_upload.sse_customer_algorithm") { c.complete_multipart_upload(base.merge(sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--sse_customer_key")
observe("complete_multipart_upload.sse_customer_key") { c.complete_multipart_upload(base.merge(sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-complete_multipart_upload--sse_customer_key_md5")
observe("complete_multipart_upload.sse_customer_key_md5") { c.complete_multipart_upload(base.merge(sse_customer_key_md5: "sample")).context.http_response.status_code }

base = {:bucket => "bucket", :key => "object", :upload_id => "sample"}
c = peer_client("input-abort_multipart_upload--bucket")
observe("abort_multipart_upload.bucket") { c.abort_multipart_upload(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-abort_multipart_upload--key")
observe("abort_multipart_upload.key") { c.abort_multipart_upload(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-abort_multipart_upload--upload_id")
observe("abort_multipart_upload.upload_id") { c.abort_multipart_upload(base.merge(upload_id: "sample")).context.http_response.status_code }
c = peer_client("input-abort_multipart_upload--request_payer")
observe("abort_multipart_upload.request_payer") { c.abort_multipart_upload(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-abort_multipart_upload--expected_bucket_owner")
observe("abort_multipart_upload.expected_bucket_owner") { c.abort_multipart_upload(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-abort_multipart_upload--if_match_initiated_time")
observe("abort_multipart_upload.if_match_initiated_time") { c.abort_multipart_upload(base.merge(if_match_initiated_time: Time.utc(2025, 3, 4, 5, 6, 7))).context.http_response.status_code }

base = {:bucket => "bucket", :key => "object", :tagging => {:tag_set => [{:key => "color", :value => "blue"}]}}
c = peer_client("input-put_object_tagging--bucket")
observe("put_object_tagging.bucket") { c.put_object_tagging(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-put_object_tagging--key")
observe("put_object_tagging.key") { c.put_object_tagging(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-put_object_tagging--version_id")
observe("put_object_tagging.version_id") { c.put_object_tagging(base.merge(version_id: "null")).context.http_response.status_code }
c = peer_client("input-put_object_tagging--content_md5")
observe("put_object_tagging.content_md5") { c.put_object_tagging(base.merge(content_md5: "Mhw89IbtUJFk7eweGYH+yA==")).context.http_response.status_code }
c = peer_client("input-put_object_tagging--checksum_algorithm")
observe("put_object_tagging.checksum_algorithm") { c.put_object_tagging(base.merge(checksum_algorithm: "SHA256")).context.http_response.status_code }
c = peer_client("input-put_object_tagging--tagging")
observe("put_object_tagging.tagging") { c.put_object_tagging(base.merge(tagging: {:tag_set => [{:key => "color", :value => "blue"}]})).context.http_response.status_code }
c = peer_client("input-put_object_tagging--expected_bucket_owner")
observe("put_object_tagging.expected_bucket_owner") { c.put_object_tagging(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-put_object_tagging--request_payer")
observe("put_object_tagging.request_payer") { c.put_object_tagging(base.merge(request_payer: "requester")).context.http_response.status_code }

base = {:bucket => "bucket", :key => "object"}
c = peer_client("input-get_object_tagging--bucket")
observe("get_object_tagging.bucket") { c.get_object_tagging(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-get_object_tagging--key")
observe("get_object_tagging.key") { c.get_object_tagging(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-get_object_tagging--version_id")
observe("get_object_tagging.version_id") { c.get_object_tagging(base.merge(version_id: "null")).context.http_response.status_code }
c = peer_client("input-get_object_tagging--expected_bucket_owner")
observe("get_object_tagging.expected_bucket_owner") { c.get_object_tagging(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-get_object_tagging--request_payer")
observe("get_object_tagging.request_payer") { c.get_object_tagging(base.merge(request_payer: "requester")).context.http_response.status_code }

base = {:bucket => "bucket", :key => "object", :object_attributes => ["ObjectSize"]}
c = peer_client("input-get_object_attributes--bucket")
observe("get_object_attributes.bucket") { c.get_object_attributes(base.merge(bucket: "bucket")).context.http_response.status_code }
c = peer_client("input-get_object_attributes--key")
observe("get_object_attributes.key") { c.get_object_attributes(base.merge(key: "object")).context.http_response.status_code }
c = peer_client("input-get_object_attributes--version_id")
observe("get_object_attributes.version_id") { c.get_object_attributes(base.merge(version_id: "null")).context.http_response.status_code }
c = peer_client("input-get_object_attributes--max_parts")
observe("get_object_attributes.max_parts") { c.get_object_attributes(base.merge(max_parts: 7)).context.http_response.status_code }
c = peer_client("input-get_object_attributes--part_number_marker")
observe("get_object_attributes.part_number_marker") { c.get_object_attributes(base.merge(part_number_marker: 7)).context.http_response.status_code }
c = peer_client("input-get_object_attributes--sse_customer_algorithm")
observe("get_object_attributes.sse_customer_algorithm") { c.get_object_attributes(base.merge(sse_customer_algorithm: "AES256")).context.http_response.status_code }
c = peer_client("input-get_object_attributes--sse_customer_key")
observe("get_object_attributes.sse_customer_key") { c.get_object_attributes(base.merge(sse_customer_key: "ffffffffffffffffffffffffffffffff")).context.http_response.status_code }
c = peer_client("input-get_object_attributes--sse_customer_key_md5")
observe("get_object_attributes.sse_customer_key_md5") { c.get_object_attributes(base.merge(sse_customer_key_md5: "sample")).context.http_response.status_code }
c = peer_client("input-get_object_attributes--request_payer")
observe("get_object_attributes.request_payer") { c.get_object_attributes(base.merge(request_payer: "requester")).context.http_response.status_code }
c = peer_client("input-get_object_attributes--expected_bucket_owner")
observe("get_object_attributes.expected_bucket_owner") { c.get_object_attributes(base.merge(expected_bucket_owner: "000000000000")).context.http_response.status_code }
c = peer_client("input-get_object_attributes--object_attributes")
observe("get_object_attributes.object_attributes") { c.get_object_attributes(base.merge(object_attributes: ["ObjectSize"])).context.http_response.status_code }
