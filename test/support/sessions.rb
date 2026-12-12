# frozen_string_literal: true

require_relative "../../oracle/conformance"
require "fileutils"

# Record the connection that carried each request, not just a Connection header.
class SessionPeer < ConformancePeer
  attr_accessor :tunnel_port

  def serve(socket)
    @accepted = (@accepted || 0) + 1
    id = @accepted
    while (line = socket.gets)
      method, route = line.split
      headers = {}
      while (line = socket.gets) && line != "\r\n"
        key, value = line.split(":", 2)
        headers[key.downcase] = value.strip
      end
      auth = headers["proxy-authorization"]
      if auth && (!tunnel_port || auth != "Basic " + Base64.strict_encode64("test+name:local"))
        raise "unexpected proxy authorization"
      end
      if method == "CONNECT"
        raise "unexpected tunnel" unless route == "127.0.0.1:#{tunnel_port}"
        @requests << [auth ? "authorized" : "connect", id]
        TCPSocket.open("127.0.0.1", tunnel_port) do |local|
          socket.write("HTTP/1.1 200 OK\r\n\r\n")
          loop do
            source = IO.select([socket, local]).first.first
            dest = source == local ? socket : local
            chunk = source.read_nonblock(16_384, exception: false)
            break if chunk.nil?
            dest.write(chunk) unless chunk == :wait_readable
          end
        end
        return
      end
      raise "proxy target form" unless route.start_with?("http://") == !!tunnel_port
      key = URI.parse(route).path.split("/").last
      raise "proxy authorization missing" unless !!auth == (key == "auth")
      @requests << [key, id]
      count = @counts[key] += 1
      return if key == "drop" || (key == "drop-once" && count == 1)
      if key == "stall"
        sleep 0.4
        return
      end
      if method == "PUT"
        @requests.last << headers["expect"]
        socket.write("HTTP/1.1 100 Continue\r\n\r\n") if headers["expect"]
        @requests.last << socket.read(3)
      end
      code = key == "denied" ? 403 : 200
      body = method == "GET" ? "ok" : ""
      close = key == "close" ? "Connection: close\r\n" : ""
      socket.write("HTTP/1.1 #{code} Test\r\n#{close}Content-Length: #{body.bytesize}\r\n\r\n#{body}")
      return if %w[close silent].include?(key)
    end
  rescue OpenSSL::SSL::SSLError => error
    # The child can exit with idle TLS sessions still in its pool.
    raise unless error.message.include?("unexpected eof")
  end
end

module SessionChecks
  EXPECTED = {
    "defaults"=>[[0, 0, 5, 1], %w[first second], [1, 1]],
    "expiry"=>[[0, 0], %w[warm warm later later], [2, 2, 3, 3]],
    "closed"=>[[0, 0], %w[close still-open silent again again], [1, 4, 4, 5, 5]],
    "dropped"=>[[1, 0], %w[before drop-once drop-once after], [5, 5, 6, 6]],
    "no-retry"=>[["EOFError", 0, 0], %w[drop final final], [6, 7, 7]],
    "consumer"=>[["Aws::S3::Plugins::NonRetryableStreamingError", 0, 0], %w[callback next next], [7, 8, 8]],
    "service"=>[["Forbidden", 0], %w[denied accepted], [8, 8]],
    "options"=>[[0, 0, 0, 0], %w[open read continue normal], [9, 10, 11, 8]],
    "upload"=>[0, %w[immediate wait after-upload], [12, 8, 8]],
    "proxy"=>[[0, 0, 0, 0], %w[direct], [8]],
    "tls"=>[[0, 0, 0, "OpenSSL::SSL::SSLError", 0], [], []],
    "tunnel"=>[[0, "OpenSSL::SSL::SSLError", 0], [], []],
    "clear"=>[[0, 0], %w[old new new], [8, 13, 13]],
    "ports"=>[[0, 0, 0, 0], %w[here here], [13, 13]],
    "timeout"=>[["Net::ReadTimeout", 0, 0], %w[timed stall recovered recovered], [14, 14, 15, 15]],
    "stores"=>[[0, 0, "OpenSSL::SSL::SSLError", 0], [], []]
  }.freeze

  def self.exercise(cmd)
    Dir.mktmpdir("s3pkg-sessions-") do |dir|
      direct = SessionPeer.new
      other = SessionPeer.new
      tls = SessionPeer.new(tls_dir: dir)
      proxy = SessionPeer.new
      proxy.tunnel_port = URI(tls.endpoint).port
      FileUtils.cp(tls.ca_file, tls.ca_file + ".copy")
      vars = Conformance.environment.merge("S3_CASE_ENDPOINT"=>direct.endpoint, "S3_TEST_TLS"=>tls.endpoint,
                                          "S3_TEST_CA"=>tls.ca_file, "S3_TEST_OTHER"=>other.endpoint, "S3_TEST_PROXY"=>proxy.endpoint)
      out, _, status = Open3.capture3(vars, *cmd)
      raise "session client failed" unless status.success?
      rows = out.lines.map { |line| JSON.parse(line) }
      raise "session inventory" unless rows.map(&:first) == EXPECTED.keys
      errors = []
      EXPECTED.each do |label, (value, keys, sockets)|
        result = rows.assoc(label)
        calls = direct.requests.select { |key, _| keys.include?(key) }
        unless result == [label, "ok", value] && calls.map(&:first) == keys && calls.map { |v| v[1] } == sockets
          errors << "#{label} #{result.drop(1).inspect} #{calls.inspect}"
        end
      end
      errors << "port isolation" unless other.requests == [["there",1], ["there",1]]
      errors << "upload framing" unless direct.requests.assoc("immediate")&.drop(2) == [nil, "abc"] &&
                                       direct.requests.assoc("wait")&.drop(2) == ["100-continue", "def"]
      forwarded = [["proxied",1], ["auth",2], ["proxied",1], ["authorized",3], ["connect",4], ["connect",5]]
      errors << "proxy #{proxy.requests.inspect}" unless proxy.requests == forwarded
      secure = [["one",1], ["other",2], ["back",1], ["trusted",1], ["tunnel",3], ["tunnel",3],
                ["store",4], ["store",4], ["store",4]]
      errors << "TLS #{tls.requests.inspect}" unless tls.requests == secure
      raise errors.join("\n") unless errors.empty?
    ensure
      [proxy, tls, direct, other].compact.each(&:close)
    end
  end

  def self.threads(command)
    peer = SessionPeer.new
    env = Conformance.environment.merge("S3_CASE_ENDPOINT"=>peer.endpoint)
    raise "concurrent client" unless system(env, *command, File.join(__dir__, "session_threads.rb"))
    expected = [["held",1], ["parallel",2], ["returned",2], ["returned",1]]
    raise "parallel lease #{peer.requests.inspect}" unless peer.requests == expected
  ensure
    peer.close
  end
end

if $PROGRAM_NAME == __FILE__
  ruby = ENV.fetch("RUBY", RbConfig.ruby)
  source = File.join(__dir__, "session_client.rb")
  Dir.mktmpdir("s3pkg-session-") do |dir|
    bin = File.join(dir, "sessions")
    Conformance.compile(source, bin)
    commands = [[ruby, "-I" + Conformance::ROOT]]
    commands << [ruby, "-r" + File.join(Conformance::ROOT, "oracle/versions")] if ARGV.include?("--gem")
    commands.each do |cmd|
      SessionChecks.exercise(cmd + [source])
      SessionChecks.threads(cmd)
    end
    SessionChecks.exercise([bin])
    puts "HTTP sessions PASS (#{SessionChecks::EXPECTED.size} traces per client, CRuby concurrent leases)"
  end
end
