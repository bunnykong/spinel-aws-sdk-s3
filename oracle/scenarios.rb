# frozen_string_literal: true
require_relative "assertions"
require_relative "scenarios/head_object"
require_relative "scenarios/get_object"
require_relative "scenarios/put_object"
require_relative "scenarios/delete_object"
require_relative "scenarios/copy_object"
require_relative "scenarios/list_objects_v2"
require_relative "scenarios/presigned_url"
require_relative "scenarios/presigned_request"
require_relative "scenarios/stream_get"
require_relative "scenarios/tls"
require_relative "scenarios/delete_objects"
require_relative "scenarios/list_object_versions"
require_relative "scenarios/create_multipart_upload"
require_relative "scenarios/upload_part"
require_relative "scenarios/upload_part_copy"
require_relative "scenarios/complete_multipart_upload"
require_relative "scenarios/abort_multipart_upload"
require_relative "scenarios/put_object_tagging"
require_relative "scenarios/get_object_tagging"
require_relative "scenarios/get_object_attributes"

module Scenarios
  def self.run(name, client)
    case name
    when "head_object" then head_object(client)
    when "get_object" then get_object(client)
    when "put_object" then put_object(client)
    when "delete_object" then delete_object(client)
    when "copy_object" then copy_object(client)
    when "list_objects_v2" then list_objects_v2(client)
    when "presigned_url" then presigned_url(client)
    when "presigned_request" then presigned_request(client)
    when "stream_get" then stream_get(client)
    when "tls" then tls(client)
    when "delete_objects" then delete_objects(client)
    when "list_object_versions" then list_object_versions(client)
    when "create_multipart_upload" then create_multipart_upload(client)
    when "upload_part" then upload_part(client)
    when "upload_part_copy" then upload_part_copy(client)
    when "complete_multipart_upload" then complete_multipart_upload(client)
    when "abort_multipart_upload" then abort_multipart_upload(client)
    when "put_object_tagging" then put_object_tagging(client)
    when "get_object_tagging" then get_object_tagging(client)
    when "get_object_attributes" then get_object_attributes(client)
    else raise ArgumentError, "unknown scenario #{name}"
    end
  end
end
