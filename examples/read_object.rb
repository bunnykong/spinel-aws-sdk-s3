# frozen_string_literal: true

require "aws-sdk-s3"
require "openssl"
require "uri"

endpoint = ENV.fetch("S3_ENDPOINT", "http://127.0.0.1:9000")
uri = URI.parse(endpoint)
raise "this example uses a loopback S3 server" unless %w[127.0.0.1 localhost].include?(uri.hostname)

client = Aws::S3::Client.new(region: "us-east-1", endpoint: endpoint, force_path_style: true,
                           ssl_ca_bundle: ENV["AWS_CA_BUNDLE"])
digest = OpenSSL::Digest.new("SHA256")
object = client.get_object(bucket: ENV.fetch("S3_BUCKET"), key: ENV.fetch("S3_KEY")) do |chunk|
  digest.update(chunk)
end
puts "#{object.content_length} bytes  sha256=#{digest.hexdigest}"
