# frozen_string_literal: true

require "socket"
require "open3"
require "tmpdir"
require "json"
require "uri"

class ScriptedPeer
  def initialize
    @listener = TCPServer.new("127.0.0.1", 0)
    @counts = Hash.new(0)
    @uploads = []
  end

  def exercise(command, dir)
    endpoint = "http://127.0.0.1:#{@listener.local_address.ip_port}"
    env = {"S3_TEST_ENDPOINT" => endpoint, "S3_TEST_DIR" => dir, "NO_PROXY" => "127.0.0.1", "no_proxy" => "127.0.0.1"}
    worker = Thread.new do
      loop do
        socket = @listener.accept
        begin
          serve(socket)
        ensure
          socket.close
        end
      end
    rescue IOError, Errno::EBADF
      raise unless @listener.closed?
    end
    out, err, ok = Open3.capture3(env, *command)
    raise "protocol client failed: #{err.lines.first(4).join}" unless ok.success?
    counts = {"attributes" => 1, "checksums" => 1, "denied" => 1, "condition" => 1, "embedded-copy" => 1, "embedded-part" => 1, "embedded-complete" => 1,
              "once" => 1, "unavailable" => 2, "throttled" => 2, "disconnect" => 2, "resend" => 2, "plain" => 1, "orchard" => 1}
    counts.merge!("truncated-file" => 1, "truncated-block" => 1, "caller-error" => 1, "redirect" => 1)
    raise "attempt counts differ: #{@counts.inspect}" unless @counts == counts
    raise "upload replay differs" unless @uploads == ["body\0" * 817] * 2
    out.lines.map { |line| JSON.parse(line) }
  ensure
    @listener.close
    worker&.value
  end

  def serve(socket)
    line = socket.gets
    return unless line
    method, target = line.split
    headers = {}
    while (line = socket.gets) && line != "\r\n"
      k, v = line.split(":", 2)
      headers[k.downcase] = v.strip
    end
    socket.write("HTTP/1.1 100 Continue\r\n\r\n") if headers["expect"] == "100-continue"
    body = socket.read(headers.fetch("content-length", "0").to_i)
    key = URI.parse(target).path.split("/").last
    count = @counts[key] += 1
    status = 200
    fields = {}
    response = ""
    case key
    when "checksums"
      fields.merge!("x-amz-checksum-crc64nvme" => "AQIDBAUGBwg=", "x-amz-checksum-sha256" => "YWJj",
                    "x-amz-checksum-type" => "FULL_OBJECT", "x-amz-mp-parts-count" => "4", "Content-Length" => "45",
                    "x-amz-version-id" => "v", "etag" => '"piece"', "x-amz-meta-tone" => "blue",
                    "Last-Modified" => "Mon, 10 Aug 2020 10:20:30 GMT")
    when "attributes"
      raise "attribute list changed" unless headers["x-amz-object-attributes"] == "ETag, Checksum, ObjectParts, StorageClass, ObjectSize"
      response = "<GetObjectAttributesOutput><ETag>joined</ETag><ObjectSize>77</ObjectSize><StorageClass>STANDARD</StorageClass>" \
                 "<Checksum><ChecksumSHA256>YWJj</ChecksumSHA256><ChecksumType>COMPOSITE</ChecksumType></Checksum>" \
                 "<ObjectParts><PartsCount>1</PartsCount><Part><PartNumber>1</PartNumber><Size>77</Size>" \
                 "<ChecksumCRC64NVME>AQIDBAUGBwg=</ChecksumCRC64NVME></Part></ObjectParts></GetObjectAttributesOutput>"
    when "denied" then status = 403
    when "condition" then status = 412
    when "embedded-copy", "embedded-part", "embedded-complete"
      code = {"embedded-copy" => "NoSuchKey", "embedded-part" => "InvalidPart", "embedded-complete" => "InvalidPartOrder"}.fetch(key)
      response = " \n<Error><Code>#{code}</Code><Message>fixture</Message></Error>"
    when "once", "throttled", "unavailable", "disconnect"
      return if key == "disconnect" && count == 1
      if count == 1
        status = {"once" => 503, "unavailable" => 502, "throttled" => 400}.fetch(key)
        response = "<Error><Code>#{key == 'unavailable' ? 'InternalError' : 'SlowDown'}</Code></Error>"
      else
        response = "retried"
      end
    when "resend"
      @uploads << body
      status = count == 1 ? 503 : 200
      fields["ETag"] = '"stored"'
      response = "<Error><Code>SlowDown</Code></Error>" if status == 503
    when "caller-error" then response = "deliver once"
    when "plain" then response = "<Error><Code>SlowDown</Code></Error>"
    when "orchard"
      response = "<DeleteResult><Deleted><Key>a</Key><DeleteMarker>true</DeleteMarker><DeleteMarkerVersionId>m</DeleteMarkerVersionId>" \
                 "</Deleted><Error><Key>b</Key><VersionId>v</VersionId><Code>AccessDenied</Code><Message>denied</Message></Error></DeleteResult>"
    when "truncated-block", "truncated-file"
      fields["Content-Length"] = "8"
      response = "half"
    when "redirect"
      status = 307
      fields["Location"] = "/orchard/unexpected"
    else raise "unexpected request #{method} #{key}"
    end
    fields["Connection"] = "close"
    fields["Content-Length"] ||= response.bytesize.to_s
    socket.write("HTTP/1.1 #{status} Fixture\r\n")
    fields.each { |k, v| socket.write("#{k}: #{v}\r\n") }
    socket.write("\r\n" + response)
  end
end

if $PROGRAM_NAME == __FILE__
  root = File.expand_path("../..", __dir__)
  runner = File.join(__dir__, "protocol_package.rb")
  Dir.mktmpdir("s3pkg-protocol-") do |dir|
    bin = File.join(dir, "protocol")
    raise "Spinel build failed" unless system(ENV.fetch("SPINEL", "spinel"), "-I" + root, runner, "-o", bin)
    rows = [[RbConfig.ruby, "-I" + root, runner], [bin]].map { |cmd| ScriptedPeer.new.exercise(cmd, dir) }
    raise "CRuby and Spinel protocol results differ" unless rows[0] == rows[1]
    if ARGV.include?("--gem")
      gem = ScriptedPeer.new.exercise([RbConfig.ruby, File.join(root, "oracle/protocol_gem.rb")], dir)
      unless gem == rows[0]
        index = (0...[gem.size, rows[0].size].max).find { |n| gem[n] != rows[0][n] }
        raise "protocol row #{index} differs: #{[gem[index], rows[0][index]].inspect}"
      end
    end
    puts "Loopback protocol cases passed on #{ARGV.include?('--gem') ? 'three runtimes' : 'CRuby and Spinel'}"
  end
end
