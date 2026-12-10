require_relative "common"
def sparse_values(response)
  response.data.members.map do |name|
    value = response[name]
    summary = case value
              when Struct then value.to_h
              when StringIO then value.read
              else value
              end
    [name, value.class.name, value.nil?, summary]
  end
end

observe("head_object") { sparse_values(peer_client("sparse-head_object").head_object({:bucket => "bucket", :key => "object"})) }
observe("get_object") { sparse_values(peer_client("sparse-get_object").get_object({:bucket => "bucket", :key => "object"})) }
observe("put_object") { sparse_values(peer_client("sparse-put_object").put_object({:body => "payload", :bucket => "bucket", :key => "object"})) }
observe("delete_object") { sparse_values(peer_client("sparse-delete_object").delete_object({:bucket => "bucket", :key => "object"})) }
observe("delete_objects") { sparse_values(peer_client("sparse-delete_objects").delete_objects({:bucket => "bucket", :delete => {:objects => [{:key => "object"}], :quiet => false}})) }
observe("copy_object") { sparse_values(peer_client("sparse-copy_object").copy_object({:bucket => "bucket", :copy_source => "bucket/source%20key?versionId=v%2B1", :key => "object"})) }
observe("list_objects_v2") { sparse_values(peer_client("sparse-list_objects_v2").list_objects_v2({:bucket => "bucket"})) }
observe("list_object_versions") { sparse_values(peer_client("sparse-list_object_versions").list_object_versions({:bucket => "bucket"})) }
observe("create_multipart_upload") { sparse_values(peer_client("sparse-create_multipart_upload").create_multipart_upload({:bucket => "bucket", :key => "object"})) }
observe("upload_part") { sparse_values(peer_client("sparse-upload_part").upload_part({:body => "payload", :bucket => "bucket", :key => "object", :part_number => 1, :upload_id => "sample"})) }
observe("upload_part_copy") { sparse_values(peer_client("sparse-upload_part_copy").upload_part_copy({:bucket => "bucket", :copy_source => "bucket/source%20key?versionId=v%2B1", :key => "object", :part_number => 1, :upload_id => "sample"})) }
observe("complete_multipart_upload") { sparse_values(peer_client("sparse-complete_multipart_upload").complete_multipart_upload({:bucket => "bucket", :key => "object", :multipart_upload => {:parts => [{:part_number => 1, :etag => "\"sample\""}]}, :upload_id => "sample"})) }
observe("abort_multipart_upload") { sparse_values(peer_client("sparse-abort_multipart_upload").abort_multipart_upload({:bucket => "bucket", :key => "object", :upload_id => "sample"})) }
observe("put_object_tagging") { sparse_values(peer_client("sparse-put_object_tagging").put_object_tagging({:bucket => "bucket", :key => "object", :tagging => {:tag_set => [{:key => "color", :value => "blue"}]}})) }
observe("get_object_tagging") { sparse_values(peer_client("sparse-get_object_tagging").get_object_tagging({:bucket => "bucket", :key => "object"})) }
observe("get_object_attributes") { sparse_values(peer_client("sparse-get_object_attributes").get_object_attributes({:bucket => "bucket", :key => "object", :object_attributes => ["ObjectSize"]})) }
