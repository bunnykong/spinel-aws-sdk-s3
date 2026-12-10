require_relative "common"

def parts(url, headers)
  u = URI.parse(url)
  fields = URI.decode_www_form(u.query).to_h
  [u.scheme + "://" + u.authority + u.path, fields["X-Amz-Expires"], fields["X-Amz-SignedHeaders"],
   headers.sort, fields["X-Amz-Security-Token"], fields.reject { |k, _| k.start_with?("X-Amz-") }.sort,
   fields["X-Amz-Signature"]]
end

args = {bucket: "orchard", key: "/a b+c%/~=Ω//z", time: Time.utc(2023, 6, 5, 4, 3, 2)}
cases = [["regional", {}], ["regional-path", {force_path_style: true}],
         ["ipv4", {endpoint: "http://127.0.0.1:9123/base/"}],
         ["dns", {endpoint: "http://store.test:9123/base/"}],
         ["https-dns", {endpoint: "https://store.test:9123/base/"}],
         ["dns-path", {endpoint: "http://store.test:9123/base/", force_path_style: true}]]
cases.each do |name, cfg|
  p = Aws::S3::Presigner.new(client: Aws::S3::Client.new(options.merge(cfg)))
  %w[orchard orchard.blue Orchard 192.0.2.1].each do |bucket|
    observe("addr/#{name}/#{bucket}") { parts(p.presigned_url(:get_object, args.merge(bucket: bucket)), {}) }
  end
end
%w[us-east-1 aws-global cn-north-1 us-gov-west-1 us-iso-east-1 us-isob-east-1 eu-isoe-west-1
   us-isof-south-1 eusc-de-east-1 fips-us-east-1 us-east-1-fips].each do |region|
  observe("region/" + region) do
    s = Aws::S3::Presigner.new(client: Aws::S3::Client.new(options.merge(region: region)))
    parts(s.presigned_url(:get_object, args.dup), {})
  end
end
p = Aws::S3::Presigner.new(client: Aws::S3::Client.new(options))
["space + % ~ = * Ω", "/leading", "two//slashes", "trailing/", "a/./b/../c", "%2B", "soap"].each do |k|
  observe("key/" + k) { parts(p.presigned_url(:get_object, args.merge(key: k)), {}) }
end
[0, -1, 1, 900, 604800, 604801, 1.25, "90", nil].each do |v|
  observe("expires/" + v.inspect) { parts(p.presigned_url(:get_object, args.merge(expires_in: v)), {}) }
end
[
  ["range", :get_object, {range: "bytes=2-5"}],
  ["condition", :get_object, {if_match: '"first"'}],
  ["response", :get_object, {response_cache_control: "private", response_content_language: "fr",
                             response_content_encoding: "gzip", response_expires: Time.utc(2027)}],
  ["basic-get", :get_object, {response_content_disposition: "inline", response_content_type: "text/plain", version_id: "v/+="}],
  ["part", :upload_part, {upload_id: "u/+", part_number: 3, checksum_algorithm: "SHA256", checksum_sha256: "AQID"}],
  ["put", :put_object, {metadata: {"tone" => "blue"}, content_type: "text/plain", server_side_encryption: "AES256"}],
  ["put-mixed", :put_object, {metadata: {"Title" => "blue  moon", "LAbeL" => "fine"}}],
  ["put-cache", :put_object, {cache_control: "public", content_disposition: "inline", tagging: "tone=blue"}],
  ["payer", :get_object, {request_payer: "requester"}],
  ["whitelist", :get_object, {if_match: '"first"', whitelist_headers: ["if-match"]}],
  ["virtual", :get_object, {virtual_host: true}],
  ["scheme", :get_object, {secure: false}],
  ["head", :head_object, {}],
  ["delete", :delete_object, {}],
  ["unknown", :get_object, {mispelled: "v"}]
].each do |name, op, opts|
  observe("url/" + name) { parts(p.presigned_url(op, args.merge(opts)), {}) }
  observe("request/" + name) do
    url, headers = p.presigned_request(op, args.merge(opts))
    parts(url, headers)
  end
end
{delete_objects: {delete: {objects: [{key: "k"}]}}, copy_object: {copy_source: "orchard/from"},
 list_objects_v2: {}, list_object_versions: {}, create_multipart_upload: {},
 upload_part_copy: {upload_id: "u", part_number: 1, copy_source: "orchard/from"},
 complete_multipart_upload: {upload_id: "u", multipart_upload: {parts: [{part_number: 1, etag: '"v"'}]}},
 abort_multipart_upload: {upload_id: "u"}, put_object_tagging: {tagging: {tag_set: [{key: "a", value: "b"}]}},
 get_object_tagging: {}, get_object_attributes: {object_attributes: ["ObjectSize"]}}.each do |op, fields|
  call = args.merge(fields)
  call.delete(:key) if [:delete_objects, :list_objects_v2, :list_object_versions].include?(op)
  observe("other-op/" + op.to_s) { parts(p.presigned_url(op, call), {}) }
end
observe("ctor/default-presigner") do
  signer = Aws::S3::Presigner.new
  parts(signer.presigned_url(:get_object, args.dup), {})
end
