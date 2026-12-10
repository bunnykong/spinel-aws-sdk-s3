# Both SDKs run all request-building and redirect handlers. The HTTP boundary
# below is an in-memory fixture; it has no network implementation.
require_relative "../conformance/common"
require "net/http"

module RedirectFixture
  class << self
    attr_accessor :location, :trace
  end
  class Reply
    attr_reader :code
    def initialize(code, fields, body)
      @code, @fields, @body = code, fields, body
    end
    def each_header(&block) = @fields.each(&block)
    def to_hash = @fields.transform_values { |v| [v] }
    def read_body
      yield @body unless @body.empty?
    end
  end
end

module RedirectFixture
  class Connection
    def initialize(host)
      @host = host
    end
    def request(req)
      raise "unknown fixture" unless %w[first.invalid second.invalid].include?(@host)
      raise "unexpected additional request" if RedirectFixture.trace.length >= 2
      RedirectFixture.trace << [@host, !req["authorization"].nil?, !req["x-amz-security-token"].nil?]
      response = if RedirectFixture.trace.length == 1
                   Reply.new("307", {"location" => RedirectFixture.location, "content-length" => "0"}, "")
                 else
                   Reply.new("200", {"content-length" => "5"}, "moved")
                 end
      yield response
      response
    end
  end
end

# Replace only the transport connection. Signing and redirect handling remain
# the implementations under review. Neither adapter opens a socket.
module Aws
  module S3
    class Transport
      def connection(uri) = RedirectFixture::Connection.new(uri.hostname)
    end
  end
end
class Net::HTTP
  def start = self
  def request(req, &block) = RedirectFixture::Connection.new(address).request(req, &block)
end

[
  ["absolute", "https://second.invalid/object"],
  ["network-path", "//second.invalid/object"],
  ["relative", "/object"],
  ["unsupported-scheme", "ftp://second.invalid/object"],
  ["query-only", "?page=one"]
].each do |kind, location|
  [true, false].each do |follow|
    RedirectFixture.location = location
    RedirectFixture.trace = []
    client = Aws::S3::Client.new(region: "eu-west-2", endpoint: "https://first.invalid", force_path_style: true,
                                 retry_mode: "standard", max_attempts: 1, follow_redirects: follow,
                                 access_key_id: "fixture", secret_access_key: "fixture-only", session_token: "fixture-only")
    answer = begin
      ["ok", client.get_object(bucket: "bucket", key: "object").body.read]
    rescue StandardError => error
      ["error", error.class.name]
    end
    puts JSON.generate(["#{kind}-#{follow}", answer, RedirectFixture.trace])
  end
end

# The in-memory adapter records both authorities without opening a socket.
client = Aws::S3::Client.new(region: "eu-west-2", endpoint: "https://first.invalid", force_path_style: true,
                             retry_mode: "standard", max_attempts: 1,
                             access_key_id: "fixture", secret_access_key: "fixture-only", session_token: "fixture-only")
[
  ["body-to-other-origin", "https://second.invalid/object"],
  ["body-to-other-port", "https://first.invalid:4433/object"],
  ["body-to-other-scheme", "http://first.invalid/object"],
  ["batch-body-redirect", "https://first.invalid/batch"]
].each do |label, location|
  RedirectFixture.location = location
  RedirectFixture.trace = []
  result = begin
    if label == "batch-body-redirect"
      client.delete_objects(bucket: "bucket", delete: {objects: [{key: "one"}]})
    else
      client.put_object(bucket: "bucket", key: "object", body: "body")
    end
    ["ok"]
  rescue StandardError => error
    ["error", error.class.name]
  end
  puts JSON.generate([label, result, RedirectFixture.trace])
end
