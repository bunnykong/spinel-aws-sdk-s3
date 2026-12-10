require_relative "common"

p = {bucket: "bucket", key: "key"}
[301,302,304,305,307,308,400,401,403,404,405,408,409,411,412,413,414,415,416,418,422,423,425,429,500,501,502,503,504,505].each do |status|
  name = "status-" + status.to_s
  observe(name) { peer_client(name, {follow_redirects: false}).head_object(p); "success" }
end
{
  301 => %w[PermanentRedirect],
  307 => %w[TemporaryRedirect],
  400 => %w[BadDigest EntityTooSmall EntityTooLarge InvalidArgument InvalidDigest InvalidPart InvalidPartOrder
            InvalidRequest InvalidTag KeyTooLongError MalformedXML RequestTimeout AuthorizationHeaderMalformed
            InvalidObjectState InvalidStorageClass InvalidToken ExpiredToken IncompleteBody InvalidBucketName
            Throttling RequestThrottled TooManyRequestsException],
  403 => %w[AccessDenied InvalidAccessKeyId SignatureDoesNotMatch RequestTimeTooSkewed InvalidObjectState],
  404 => %w[NoSuchBucket NoSuchKey NoSuchVersion NoSuchUpload NotFound],
  405 => %w[MethodNotAllowed], 409 => %w[ConditionalRequestConflict OperationAborted BucketAlreadyExists],
  412 => %w[PreconditionFailed], 416 => %w[InvalidRange],
  500 => %w[InternalError], 503 => %w[ServiceUnavailable SlowDown]
}.each do |status, codes|
  codes.each do |code|
    name = "xml-" + code + "-" + status.to_s
    observe(name) { peer_client(name, {follow_redirects: false}).get_object(p); "success" }
  end
end
{400 => %w[InvalidWriteOffset TooManyParts EncryptionTypeMismatch], 403 => %w[ObjectNotInActiveTierError]}.each do |status, codes|
  codes.each do |code|
    name = "xml-" + code + "-" + status.to_s
    observe(name) do
      c = peer_client(name)
      if code == "ObjectNotInActiveTierError"
        c.copy_object(p.merge(copy_source: "bucket/archived"))
      else
        c.put_object(p.merge(body: "fixture"))
      end
      "success"
    end
  end
end
%w[embedded emptyxml].each do |prefix|
  %w[copy part complete put upload delete batch abort tagset tags attributes list versions create get].each do |op|
    name = prefix + "-" + op
    observe(name) do
      c = peer_client(name)
      case op
      when "copy" then c.copy_object(p.merge(copy_source: "bucket/from")).copy_object_result.etag
      when "part" then c.upload_part_copy(p.merge(copy_source: "bucket/from", upload_id: "u", part_number: 1)).copy_part_result.etag
      when "complete" then c.complete_multipart_upload(p.merge(upload_id: "u", multipart_upload: {parts: [{part_number: 1, etag: '"e"'}]})).etag
      when "put" then c.put_object(p.merge(body: "data")).etag
      when "upload" then c.upload_part(p.merge(body: "data", upload_id: "u", part_number: 1)).etag
      when "delete" then c.delete_object(p).version_id
      when "batch" then c.delete_objects(bucket: "bucket", delete: {objects: [{key: "k"}]}).errors.size
      when "abort" then c.abort_multipart_upload(p.merge(upload_id: "u")).context.http_response.status_code
      when "tagset" then c.put_object_tagging(p.merge(tagging: {tag_set: [{key: "a", value: "b"}]})).version_id
      when "list" then c.list_objects_v2(bucket: "bucket").contents.length
      when "versions" then c.list_object_versions(bucket: "bucket").versions.size
      when "tags" then c.get_object_tagging(p).tag_set.size
      when "attributes" then c.get_object_attributes(p.merge(object_attributes: ["ObjectSize"])).object_size
      when "create" then c.create_multipart_upload(p).upload_id
      when "get" then c.get_object(p).body.read
      end
    end
  end
end
observe("partialxml-copy") do
  peer_client("partialxml-copy").copy_object(p.merge(copy_source: "bucket/from")).copy_object_result.etag
end
[true, false, nil].each do |follow|
  name = "redirect-" + (follow.nil? ? "default" : follow.to_s)
  observe(name) do
    c = peer_client(name, follow.nil? ? {} : {follow_redirects: follow})
    r = c.get_object(p)
    [r.context.http_response.status_code, r.body.read]
  end
end
observe("refused") do
  url = ENV.fetch("S3_CASE_CLOSED")
  raise "loopback only" unless URI.parse(url).hostname == "127.0.0.1"
  Aws::S3::Client.new(options.merge(endpoint: url, force_path_style: true, http_open_timeout: 0.1)).head_object(p)
  "success"
end
observe("readtimeout") { peer_client("readtimeout-head", {http_read_timeout: 0.15}).head_object(p); "success" }
