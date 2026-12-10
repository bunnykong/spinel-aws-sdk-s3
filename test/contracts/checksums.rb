require_relative "../conformance/common"

p = {bucket: "bucket", key: "record"}
%w[crc32 crc32c-good crc64-good crc32c-bad crc64-bad first-wins composite composite-first].each do |kind|
  label = "limits-digest-" + kind
  observe(label) { peer_client(label).get_object(p.merge(checksum_mode: "ENABLED")).body.read }
end
%w[SHA256 sha256 CRC32C SHA512].each do |name|
  label = "upload-limit-" + name
  observe(label) do
    begin
      c = peer_client(label)
      c.put_object(p.merge(body: "123456789", checksum_algorithm: name)).etag
    rescue ArgumentError => e
      ["ArgumentError", e.message]
    end
  end
end
observe("upload-limit-precomputed") do
  peer_client("upload-precomputed").put_object(p.merge(body: "123456789", checksum_algorithm: "CRC32C",
                                                      checksum_crc32c: "4waSgw==")).etag
end
saved = ENV.delete("AWS_REQUEST_CHECKSUM_CALCULATION")
begin
  [{}, {request_checksum_calculation: "when_supported"}].each_with_index do |settings, i|
    observe("default-put-#{i}") { peer_client("upload-default-#{i}", settings).put_object(p.merge(body: "123456789")).etag }
  end
  part = p.merge(body: "123456789", upload_id: "local", part_number: 1)
  observe("default-upload-part") do
    result = peer_client("upload-default-part").upload_part(part)
    [result.context.params[:checksum_algorithm], result.etag]
  end
  observe("required-upload-part") do
    result = peer_client("upload-required-part", request_checksum_calculation: "when_required").upload_part(part)
    [result.context.params[:checksum_algorithm], result.etag]
  end
  observe("default-batch") { peer_client("limits-batch").delete_objects(bucket: "bucket", delete: {objects: [{key: "r"}]}).deleted.size }
  observe("default-tags") { peer_client("limits-tags").put_object_tagging(p.merge(tagging: {tag_set: [{key: "k",value: "v"}]})).version_id }
ensure
  ENV["AWS_REQUEST_CHECKSUM_CALCULATION"] = saved if saved
end
%w[tags-absent tags-present].each do |label|
  observe(label) do
    data = peer_client(label).get_object_tagging(p).tag_set
    [data.class.name, data.nil?, data.size]
  end
end
observe("unknown-provider-code") do
  begin
    peer_client("xml-OrchardBusy-409").get_object(p)
  rescue Aws::Errors::ServiceError => e
    [e.class.name, e.code, e.context.http_response.status_code]
  end
end
s = Aws::S3::Presigner.new(client: Aws::S3::Client.new(options))
["get_object", :get_object].each do |op|
  [false, true].each do |virtual|
    args = {bucket: "orchard", key: "a", virtual_host: virtual, time: Time.utc(2025), response_target: "local"}
    observe("presign-hash-#{op.class.name}-#{virtual}") do
      uri = URI.parse(s.presigned_url(op, args))
      [uri.host, uri.path, args.keys.map(&:to_s).sort]
    end
  end
end
%w[orchard--zone--x-s3 arn:aws:s3:eu-west-2:000000000000:accesspoint/pear orchard.mrap orchard--ol-s3].each do |b|
  observe("presign-limit-#{b}") { URI.parse(s.presigned_url(:get_object, bucket: b, key: "a")).host }
end
