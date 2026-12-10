require_relative "../conformance/peer"
require "time"

class ContractPeer < ConformancePeer
  V1 = '"v1"'
  V2 = '"v2"'

  def response(label, count, method, route, headers)
    case label
    when /\Avalidator-/
      old = "ABCDEFGH"
      current = "12345678"
      has_tag = label.include?("with-etag")
      if count == 1
        fields = {"Content-Length" => "8"}
        fields["ETag"] = '"old"' if has_tag
        fields["ETag"] = 'W/"old"' if label.include?("-weak-")
        fields["ETag"] = "old" if label.include?("-bare-")
        fields["ETag"] = '"old", "new"' if label.include?("-tag-list-")
        return [200, fields, old.byteslice(0, 4)]
      end
      conditions = headers["if-match"].to_s.split(",").map(&:strip)
      return failure("PreconditionFailed", 412) unless conditions.empty? || conditions.include?("*") || conditions.include?('"new"')
      return [206, {"ETag"=>'"new"', "Content-Range"=>"bytes 4-7/8"}, current.byteslice(4,4)]
    when "restarted-final" then return [200, {}, "XY"]
    when /\Asink-.*-redirect\z/
      return [200, {"Content-Length"=>"8", "ETag"=>V1}, "AB"] if count == 1
      return [307, {"Location"=>@endpoint + "/restarted-final/key"}, "<Error><Code>TemporaryRedirect</Code></Error>"]
    when /\Asink-/
      return [200, {"Content-Length"=>"8","ETag"=>'"one"'}, label.include?("-zero") ? "" : "ABCD"] if count == 1
      return failure("NoSuchKey",404) if label.include?("terminal")
      return [200, {"ETag"=>'"two"'}, "XY"]
    when "redirect-query"
      return [307, {"Location"=>@endpoint+"/redirect-query-final/key?flag&value=a+b&other=a%2Bb"}, ""]
    when "redirect-query-final"
      return [200, {}, route]
    when "redirect-absent" then return [307, {}, ""]
    when "redirect-retry" then return [307, {"Location"=>@endpoint+"/redirect-retry-target/key"}, ""]
    when "redirect-retry-target"
      return failure("SlowDown",503) if count == 1
      return [200, {}, "done"]
    when /\Aenvelope-/
      fields = '<Code>InvalidObjectState</Code><Message>restore first</Message><StorageClass>GLACIER</StorageClass><AccessTier>ARCHIVE_ACCESS</AccessTier>'
      xml = case label
            when "envelope-wrapped-200" then "<ErrorResponse><Error>#{fields}</Error></ErrorResponse>"
            when "envelope-default-ns" then '<ErrorResponse xmlns="urn:orchard"><Error>'+fields+'</Error></ErrorResponse>'
            when "envelope-empty-message" then "<ErrorResponse><Error><Code>InvalidObjectState</Code><Message/></Error></ErrorResponse>"
            when "envelope-prefixed" then '<p:ErrorResponse xmlns:p="urn:orchard"><p:Error><p:Code>InvalidObjectState</p:Code><p:Message>restore first</p:Message><p:StorageClass>GLACIER</p:StorageClass></p:Error></p:ErrorResponse>'
            end
      return [label.end_with?("-200") ? 200 : 403, {"Content-Type"=>"application/xml"}, xml]
    when "typed-batch"
      return [200, {}, "<DeleteResult><Deleted><Key>leaf</Key></Deleted></DeleteResult>"]
    when /\Aintegrity-(stable|changed|conditional|short|wrongend|badstart|ignored|interrupted|three|total|unmatched|missing|own|chunked|chunkshort|chunklong)-/
      kind = Regexp.last_match(1)
      data = "ABCDEFGH"
      if count == 1
        first = {"Content-Length" => "8"}
        first["ETag"] = V1 unless kind == "missing"
        return [200, first, data[0, 4]]
      end
      if %w[changed conditional].include?(kind)
        return failure("PreconditionFailed", 412) if headers["if-match"] == V1
        return [206, {"Content-Range" => "bytes 4-7/8", "ETag" => V2}, "5678"]
      end
      return [200, {"ETag" => V1}, data] if kind == "ignored"
      return [206, {"Content-Range" => "bytes 4-7/12", "ETag" => V1}, "EFGH"] if kind == "total"
      return [206, {"Content-Range" => "bytes 4-7/8", "ETag" => V2}, "5678"] if kind == "unmatched"
      if kind.start_with?("chunk")
        suffix = {"chunked" => "EFGH", "chunkshort" => "EF", "chunklong" => "EFGHI"}.fetch(kind)
        return [206, {"Content-Range" => "bytes 4-7/8", "ETag" => V1, "Transfer-Encoding" => "chunked"}, suffix]
      end
      return [206, {"Content-Range" => "bytes 4-5/8", "ETag" => V1}, "EF"] if kind == "short"
      return [206, {"Content-Range" => "bytes 4-7/8", "ETag" => V1}, "EF"] if kind == "wrongend"
      return [206, {"Content-Range" => "bytes 3-7/8", "ETag" => V1}, "DEFGH"] if kind == "badstart"
      return failure("SlowDown", 503) if kind == "interrupted" && count == 2
      if kind == "three" && count == 2
        return [206, {"Content-Length" => "4", "Content-Range" => "bytes 4-7/8", "ETag" => V1}, "EF"]
      end
      offset = Integer(headers.fetch("range", "bytes=0-")[/\d+/])
      return [206, {"Content-Range" => "bytes #{offset}-7/8", "ETag" => V1}, data[offset..]]
    when "target-can-rewind", "target-can-rewind-file", "target-reset-file", "target-reset-memory"
      return [200, {"Content-Length" => "8"}, "ABCD"] if count == 1
      return [200, {}, "XY"]
    when /\Aupload-noreply-/
      return nil
    when /\Aupload-/
      return [200, {"ETag" => '"stored"'}, ""]
    when "redirect-loc-relative"
      return [307, {"Location" => "/redirect-landed/final?partNumber=3"}, ""]
    when "redirect-loc-absolute", "redirect-body-same"
      return [307, {"Location" => @endpoint + "/redirect-landed/final?tag=a%2Bb&word=a%20b"}, ""]
    when "redirect-landed"
      return [200, {"ETag" => '"redirected"'}, method == "GET" ? "moved" : ""]
    when "modeled-error", "wrapped-error"
      contents = "<Error><Code>InvalidObjectState</Code><Message>restore first</Message>" +
        "<StorageClass>INTELLIGENT_TIERING</StorageClass><AccessTier>DEEP_ARCHIVE_ACCESS</AccessTier></Error>"
      contents = "<ErrorResponse>#{contents}</ErrorResponse>" if label == "wrapped-error"
      return [403, {"Content-Type" => "application/xml"}, contents]
    when "scalar-empty", "scalar-duplicate", "scalar-time"
      contents = case label
                 when "scalar-empty" then "<KeyCount/><IsTruncated/><Contents><Key>a</Key><Size/></Contents>"
                 when "scalar-duplicate" then "<KeyCount>1</KeyCount><KeyCount>2</KeyCount>"
                 else "<Contents><Key>a</Key><LastModified/></Contents>"
                 end
      return [200, {}, "<ListBucketResult>#{contents}</ListBucketResult>"]
    when "scalar-epoch"
      return [200, {"Last-Modified" => "1735787045", "Expires" => "1735787051"}, ""]
    when "tags-absent", "tags-present"
      return [200, {}, label.end_with?("present") ? "<Tagging><TagSet/></Tagging>" : "<Tagging/>"]
    when /\Alimits-digest-(.+)/
      require "base64"
      require "zlib"
      value = "123456789"
      crc = Base64.strict_encode64([Zlib.crc32(value)].pack("N"))
      sha = Base64.strict_encode64(Digest::SHA256.digest(value))
      fields = case Regexp.last_match(1)
               when "crc32" then {"x-amz-checksum-crc32" => crc}
               when "crc32c-good" then {"x-amz-checksum-crc32c" => "4waSgw=="}
               when "crc64-good" then {"x-amz-checksum-crc64nvme" => "rosUhgp5mIg="}
               when "crc32c-bad" then {"x-amz-checksum-crc32c" => "AAAAAA=="}
               when "crc64-bad" then {"x-amz-checksum-crc64nvme" => "AAAAAAAAAAA="}
               when "first-wins" then {"x-amz-checksum-crc32" => crc, "x-amz-checksum-sha256" => "bad"}
               when "composite" then {"x-amz-checksum-sha256" => sha + "-2"}
               when "composite-first" then {"x-amz-checksum-crc32" => crc + "-2", "x-amz-checksum-sha256" => "bad"}
               end
      return [200, fields, value]
    when /\Askew-(standard|legacy|adaptive|env-off)/
      status, headers_out, body = failure("RequestTimeTooSkewed", 403)
      future = Time.now.utc + 3600
      headers_out["Date"] = future.httpdate
      signed_time = Time.strptime(headers.fetch("x-amz-date"), "%Y%m%dT%H%M%S%z").utc
      return [status, headers_out, body] if (signed_time - future).abs > 120
      return [200, {"ETag" => '"stored"'}, "corrected"]
    when "limits-batch", "limits-tags"
      return [200, {}, "<Response/>"]
    when "surface-checksum"
      require "base64"
      return [200, {"x-amz-checksum-sha256" => Base64.strict_encode64(Digest::SHA256.digest("bytes"))}, "bytes"]
    when "list-decimals"
      return [200, {}, '<ListBucketResult><IsTruncated>false</IsTruncated><Contents><Key>x</Key>' +
        '<LastModified>2025-01-02T03:04:05.123456789Z</LastModified></Contents></ListBucketResult>']
    when "surface-write", "surface-attrs", "surface-delete", "surface-typed-valid"
      return [200, {}, "<Response/>"]
    end
    super
  end
end

# A precondition failure may be decided from request headers. Send the final
# response immediately and count the payload bytes available on this connection.
class PreconditionPeer < ConformancePeer
  def serve(socket)
    first = socket.gets
    return unless first
    method, route = first.split
    headers = {}
    while (line = socket.gets) && line != "\r\n"
      key, value = line.split(":", 2)
      headers[key.downcase] = value.strip
    end
    xml = "<Error><Code>PreconditionFailed</Code><Message>object exists</Message></Error>"
    socket.write("HTTP/1.1 412 Precondition Failed\r\nContent-Length: #{xml.bytesize}\r\nConnection: close\r\n\r\n" + xml)
    read_bytes = 0
    while IO.select([socket], nil, nil, 0.5)
      part = socket.read_nonblock(16384, exception: false)
      break unless part.is_a?(String) && !part.empty?
      read_bytes += part.bytesize
    end
    @requests << {"label" => URI.parse(route).path.split("/")[1], "method" => method,
                  "expect" => headers["expect"], "advertised" => headers["content-length"].to_i, "bytes" => read_bytes}
  end
end
