# frozen_string_literal: true

require "aws-sdk-s3"
require "json"
require_relative "signing_cases"

class RecordingSigner < Aws::S3::Signer
  attr_reader :last

  def calculate(method, path, pairs, headers, payload_hash, stamp, raw_query = nil)
    result = super
    @last = [result.canonical_request, result.string_to_sign, result.signature]
    result
  end

  def authorize(method, path, pairs, headers, payload_hash, time, raw_query = nil)
    super(method, path, pairs, headers, payload_hash, SigningCases::CLOCK, raw_query)
  end
end

# Exercise the production request builder and signer without opening a socket.
class EmptyReply
  def code = "200"
  def read_body = yield "<Result/>"
  def each_header; end
end

class LocalConnection
  def request(req)
    yield EmptyReply.new
  end
end

class LocalTransport < Aws::S3::Transport
  def connection(uri) = LocalConnection.new
end

class RecordingClient < Aws::S3::Client
  def initialize
    super(region: SigningCases::REGION, endpoint: SigningCases::ENDPOINT, force_path_style: true,
          request_checksum_calculation: "when_required", response_checksum_validation: "when_required",
          credentials: SigningCases.credentials)
    @signer = RecordingSigner.new(SigningCases::REGION, SigningCases.credentials)
    @transport = LocalTransport.new(@signer, config)
  end
end

client = RecordingClient.new
SigningCases.operations(client) do |name, _response|
  puts JSON.generate([name, client.signer.last])
end
uri = URI.parse(SigningCases::ENDPOINT + "/after?" + SigningCases::REDIRECT_QUERY)
client.signer.authorize("GET", uri.path, [], {"host" => uri.authority},
                        OpenSSL::Digest::SHA256.hexdigest(""), SigningCases::CLOCK, uri.query)
puts JSON.generate(["redirect query", client.signer.last])
SigningCases.presigns(Aws::S3::Presigner.new(client: client)) do |name, url, headers, _type|
  puts JSON.generate([name, client.signer.last, url, headers])
end
