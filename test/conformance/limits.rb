require_relative "common"
require_relative "../support/upload_stream"

# Package-specific contracts. Use the independently known check values for
# "123456789", including the two algorithms that require CRT in the SDK.
%w[CRC32C CRC64NVME].each do |name|
  begin
    peer_client("digest-#{name}-mismatch").get_object(bucket: "bucket", key: "object", checksum_mode: "ENABLED")
    raise "#{name} mismatch went undetected"
  rescue Aws::Errors::ChecksumError
    puts JSON.generate([name, "checked"])
  end
end

begin
  peer_client("xml-OrchardStorageError-409").get_object(bucket: "bucket", key: "object")
  raise "expected a service exception"
rescue Aws::Errors::ServiceError => e
  raise "lost provider error" unless e.instance_of?(Aws::S3::Errors::ServiceError) && e.code == "OrchardStorageError"
  puts JSON.generate(["provider error", e.code, e.context.http_response.status_code])
end

def unsupported(label, field)
  yield
  raise "#{label}: no exception"
rescue ArgumentError => e
  raise "#{label}: missing option name" unless e.message.include?(field)
  puts JSON.generate([label, "ArgumentError"])
end

client = peer_client("bytes-refusal")
params = {bucket: "orchard", key: "k"}
unsupported("unknown client option", "plugins") { Aws::S3::Client.new(options.merge(plugins: [])) }
unsupported("credential provider", "credentials") { Aws::S3::Client.new(options.merge(credentials: Object.new)) }
unsupported("plugins", "handlers") { Aws::S3::Client.new(options.merge(handlers: [])) }
unsupported("cross-service bucket ARN", "bucket") { client.get_object(params.merge(bucket: "arn:aws:s3:eu-west-2:000000000000:accesspoint/pear")) }
unsupported("directory bucket", "--x-s3") { client.get_object(params.merge(bucket: "orchard--test--x-s3")) }
adapter_client = peer_client("refused-upload")
unsized = OrchardStream.new
unsupported("unsized upload", "size") { adapter_client.put_object(params.merge(body: unsized)) }
raise "read an unsized body" unless unsized.reads.zero?
positioned = SizedOrchardStream.new
positioned.read(2)
unsupported("positioned adapter", "rewind") { adapter_client.put_object(params.merge(body: positioned)) }
raise "moved a refused adapter" unless positioned.pos == 2
unsupported("declared upload size", "content_length") { client.put_object(params.merge(body: "one", content_length: 1)) }
unsupported("unknown upload checksum", "XXHASH64") { client.put_object(params.merge(body: "one", checksum_algorithm: "XXHASH64")) }
unsupported("unknown nested field", "versoin_id") do
  client.delete_objects(bucket: "bucket", delete: {objects: [{key: "one", versoin_id: "v"}]})
end
unsupported("response target", "response_target") { client.get_object(params.merge(response_target: 6)) }
unsupported("unknown operation", "list_tables") { Aws::S3::Presigner.new(client: client).presigned_url(:list_tables, params) }
unsupported("unsupported client operation", "list_buckets") { client.list_buckets }
unsupported("high-level transfer API", "TransferManager") { Aws::S3::TransferManager.new(client: client) }
unsupported("high-level resource API", "Resource") { Aws::S3::Resource.new(client: client) }
unsupported("bad integer", "max_keys") { client.list_objects_v2(bucket: "orchard", max_keys: "several") }
unsupported("bad time", "if_modified_since") { client.head_object(params.merge(if_modified_since: "unknown")) }
begin
  peer_client("ignored-resume", {max_attempts: 2}).get_object(params.merge(if_match: '"stable"')) { |_chunk| }
  raise "ignored resume offset"
rescue Seahorse::Client::NetworkingError => e
  raise unless e.message.include?("Content-Range")
  puts JSON.generate(["ignored range", e.class.name])
end
