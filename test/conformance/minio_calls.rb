require_relative "common"
require "net/http"
require "base64"
require "zlib"
require_relative "../support/upload_stream"

bucket = ENV.fetch("S3_CASE_BUCKET")
url = ENV.fetch("S3_ENDPOINT")
raise "loopback HTTPS required" unless URI.parse(url).scheme == "https" && URI.parse(url).hostname == "localhost"
client = Aws::S3::Client.new(region: "us-east-1", endpoint: url, force_path_style: true,
                             credentials: Aws::Credentials.new(ENV.fetch("AWS_ACCESS_KEY_ID"), ENV.fetch("AWS_SECRET_ACCESS_KEY")),
                             ssl_ca_bundle: ENV.fetch("AWS_CA_BUNDLE"), retry_mode: "standard", max_attempts: 1)
# Probe storage separately from request encoding. Read the exact version just written.
saved = ENV.delete("AWS_REQUEST_CHECKSUM_CALCULATION")
begin
  default_client = Aws::S3::Client.new(region: "us-east-1", endpoint: url, force_path_style: true,
                                       ssl_ca_bundle: ENV.fetch("AWS_CA_BUNDLE"), retry_mode: "standard", max_attempts: 1)
  observe("stored-default-checksum") do
    contents = "orchard\0fruit".b
    write = default_client.put_object(bucket: bucket, key: "checksum/default", body: contents, metadata: {"hue"=>"green"})
    head = client.head_object(bucket: bucket, key: "checksum/default", version_id: write.version_id, checksum_mode: "ENABLED")
    get = client.get_object(bucket: bucket, key: "checksum/default", version_id: write.version_id, checksum_mode: "ENABLED")
    expected = Base64.strict_encode64([Zlib.crc32(contents)].pack("N"))
    raise "missing stored CRC32" unless [head.checksum_crc32, get.checksum_crc32] == [expected, expected]
    [head.metadata, get.body.read == contents, get.checksum_validated, expected]
  end
  %w[whole offset unsized].each do |kind|
    stream = kind == "unsized" ? OrchardStream.new : SizedOrchardStream.new
    stream.read(2) if kind == "offset"
    params = {bucket: bucket, key: "adapter/" + kind}
    observe("put-adapter-" + kind) do
      write = default_client.put_object(params.merge(body: stream, metadata: {"color"=>"green"}))
      [write.etag, write.checksum_crc32]
    end
    observe("read-adapter-" + kind) do
      head = client.head_object(params.merge(checksum_mode: "ENABLED"))
      get = client.get_object(params.merge(checksum_mode: "ENABLED"))
      [get.body.read, head.content_length, head.checksum_crc32, get.checksum_crc32, head.metadata]
    end
  end
ensure
  ENV["AWS_REQUEST_CHECKSUM_CALCULATION"] = saved if saved
end
keys = ["notes/tide + sun", "enc/a + % ~ = é/Ω", "/leading", "double//slash", "trailing/",
        "literal/%2F", "xml/key<&>", "emoji/🌊"]
keys.each_with_index do |key, i|
  observe("roundtrip/#{i}") do
    write = client.put_object(bucket: bucket, key: key, body: "high tide", metadata: {"CoLoR" => "blue"})
    got = client.get_object(bucket: bucket, key: key, if_match: write.etag)
    [got.body.read, got.etag, got.metadata.sort, !write.version_id.to_s.empty?]
  end
end
p = {bucket: bucket, key: "enc/a + % ~ = é/Ω"}
first = client.put_object(p.merge(body: "first", cache_control: "original", content_type: "text/plain"))
client.put_object(p.merge(body: "second"))
source = bucket + "/enc/a%20%2B%20%25%20~%20%3D%20%C3%A9/%CE%A9?versionId=" + URI.encode_www_form_component(first.version_id)
observe("versioned-copy") do
  r = client.copy_object(bucket: bucket, key: "copy", copy_source: source)
  [r.copy_object_result.etag, client.get_object(bucket: bucket, key: "copy").body.read]
end
signer = Aws::S3::Presigner.new(client: client)
observe("signed-response-overrides") do
  link, headers = signer.presigned_request(:get_object, p.merge(version_id: first.version_id, response_cache_control: "private",
                                                                response_content_language: "fr", response_content_type: "text/csv"))
  uri = URI.parse(link)
  raise "loopback HTTPS required" unless uri.hostname == "localhost" && uri.scheme == "https"
  store = OpenSSL::X509::Store.new
  store.add_cert(OpenSSL::X509::Certificate.new(File.read(ENV.fetch("AWS_CA_BUNDLE"))))
  conn = Net::HTTP.new(uri.hostname, uri.port, nil)
  conn.use_ssl = true
  conn.verify_mode = OpenSSL::SSL::VERIFY_PEER
  conn.cert_store = store
  req = Net::HTTP::Get.new(uri.request_uri)
  headers.each { |k, v| req[k] = v }
  reply = conn.request(req)
  [reply.code, reply["cache-control"], reply["content-language"], reply["content-type"], reply.body]
end
observe("stored-xml-text") do
  client.put_object_tagging(p.merge(tagging: {tag_set: [{key: "first", value: "blue green"}, {key: "empty", value: ""}]}))
  client.get_object_tagging(p).tag_set.map { |t| [t.key, t.value] }.sort
end
observe("null-version") do
  r = client.get_object(bucket: bucket, key: "before-versioning", version_id: "null")
  [r.body.read, r.version_id, r.version_id.class.name]
end
