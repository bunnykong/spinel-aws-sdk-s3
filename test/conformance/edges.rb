require_relative "common"
require "set"

params = {bucket: "bucket", key: "k"}
observe("plain-write") do
  peer_client("plain-write").put_object(params.merge(body: "data")).etag
end
observe("plain-list") { peer_client("plain-list").list_objects_v2(bucket: "bucket").key_count }
observe("wrong-nested-struct") do
  wrong = Struct.new(:key).new("sample")
  peer_client("conditional-struct-class").delete_objects(bucket: "bucket", delete: {objects: [wrong]}).deleted.size
end
observe("collection-conversion") do
  c = peer_client("input-get_object_attributes--object_attributes")
  c.get_object_attributes(params.merge(object_attributes: Set.new([:ETag, :ObjectSize]))).object_size
end
observe("error-context") do
  c = peer_client("xml-NoSuchKey-404")
  begin
    c.get_object(params)
  rescue Aws::Errors::ServiceError => e
    [e.code, e.class.code, e.message, e.retryable?, e.throttling?, e.context.operation_name,
     e.context.params[:key], e.context.client.equal?(c)]
  end
end
observe("bodyless-error-message") do
  begin
    peer_client("status-404").head_object(params)
  rescue Aws::Errors::ServiceError => e
    [e.class.name, e.message, e.code]
  end
end
%w[when_supported when_required].each do |mode|
  observe("configured-download-#{mode}") do
    c = peer_client("digest-SHA256-mismatch-settings-#{mode}", {response_checksum_validation: mode})
    [c.config.response_checksum_validation, c.get_object(params).body.read]
  end
end
observe("default-download-checksum") do
  saved = ENV.delete("AWS_RESPONSE_CHECKSUM_VALIDATION")
  begin
    peer_client("digest-SHA256-mismatch-default").get_object(params).body.read
  ensure
    ENV["AWS_RESPONSE_CHECKSUM_VALIDATION"] = saved if saved
  end
end
observe("explicit-upload-checksum") do
  c = peer_client("checksum-put-settings", {request_checksum_calculation: "when_supported"})
  [c.config.request_checksum_calculation, c.put_object(params.merge(body: "orchard")).etag]
end

observe("response-struct-access") do
  r = peer_client("bytes-struct").head_object(params)
  [r.successful?, r.error, r.empty?, r.key?(:etag), r.members == r.data.members, r.count]
end

observe("callback-cause") do
  begin
    peer_client("bytes-callback-cause").get_object(params) { |_bytes, _headers| raise IOError, "closed consumer" }
  rescue Aws::S3::Plugins::NonRetryableStreamingError => error
    [error.original_error.class.name, error.original_error.message]
  end
end

observe("explicit-range-callback") do
  begin
    peer_client("bytes-range-callback").get_object(params.merge(range: "bytes=0-2")) { |*_args| raise IOError, "ranged" }
  rescue Seahorse::Client::NetworkingError => error
    [error.original_error.class.name, error.original_error.message]
  end
end

observe("string-operation") do
  signer = Aws::S3::Presigner.new(client: Aws::S3::Client.new(options))
  args = {bucket: "orchard", key: "plum", time: Time.utc(2025)}
  expected = signer.presigned_url(:get_object, args.dup)
  [signer.presigned_url("get_object", args) == expected, args.keys.sort]
end
