require_relative "../conformance/common"
p = {bucket: "bucket", key: "record"}
%w[modeled-error wrapped-error].each do |label|
  observe(label + "/identity") do
    begin
      peer_client(label).get_object(p)
    rescue Aws::Errors::ServiceError => e
      [e.class.name, e.code, e.message]
    end
  end
  observe(label + "/fields") do
    begin
      peer_client(label).get_object(p)
    rescue Aws::Errors::ServiceError => e
      [e.storage_class, e.access_tier]
    end
  end
  observe(label + "/data") do
    begin
      peer_client(label).get_object(p)
    rescue Aws::Errors::ServiceError => e
      [e.data.class.name, e.data.to_h]
    end
  end
end
observe("scalar-empty") do
  result = peer_client("scalar-empty").list_objects_v2(bucket: "bucket")
  [result.key_count, result.is_truncated, result.contents.first.size]
end
observe("scalar-duplicate") { peer_client("scalar-duplicate").list_objects_v2(bucket: "bucket").key_count }
observe("scalar-time") { peer_client("scalar-time").list_objects_v2(bucket: "bucket").contents.first.last_modified }
observe("scalar-epoch") do
  r = peer_client("scalar-epoch").head_object(p)
  [r.last_modified&.to_i, r.expires&.to_i, r.expires_string]
end
def offline_address(settings)
  client = Aws::S3::Client.new(settings)
  signer = Aws::S3::Presigner.new(client: client)
  uri = URI.parse(signer.presigned_url(:get_object, bucket: "orchard", key: "note", time: Time.utc(2025)))
  [client.config.region, uri.scheme, uri.authority, uri.path]
end
[
  ["AWS_ENDPOINT_URL_S3", "http://127.0.0.1:9123/s3"],
  ["AWS_ENDPOINT_URL", "http://127.0.0.1:9123/global"],
  ["AWS_USE_FIPS_ENDPOINT", "true"],
  ["AWS_USE_DUALSTACK_ENDPOINT", "true"],
  ["AWS_S3_US_EAST_1_REGIONAL_ENDPOINT", "regional"]
].each do |key, value|
  old = ENV[key]
  ENV[key] = value
  begin
    observe("address-#{key}") { offline_address(options.merge(region: "us-east-1", force_path_style: true)) }
  ensure
    old.nil? ? ENV.delete(key) : ENV[key] = old
  end
end

wrong = Aws::S3::Types::Object.new(key: "record")
[{objects: [wrong]}, Aws::S3::Types::Delete.new(objects: [wrong])].each_with_index do |container, i|
  observe("batch-typed-item-#{i}") do
    peer_client("surface-delete").delete_objects(bucket: "bucket", delete: container).deleted.size
  end
end
observe("typed-delete-request") do
  object = Aws::S3::Types::ObjectIdentifier.new(key: "record", version_id: "one")
  input = Aws::S3::Types::DeleteObjectsRequest.new(bucket: "bucket", delete: Aws::S3::Types::Delete.new(objects: [object]))
  peer_client("surface-typed-valid").delete_objects(input).context.http_response.status_code
end
observe("wrong-top-request") do
  peer_client("surface-delete").get_object(Aws::S3::Types::HeadObjectRequest.new(bucket: "bucket", key: "record"))
end
