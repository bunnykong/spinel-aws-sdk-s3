# frozen_string_literal: true

require "aws-sdk-s3"

def assert(label, value)
  raise label unless value
end

creds = Aws::Credentials.new("alder", "fixture-signing-value", "session/+")
opts = {credentials: creds, region: "eu-west-2"}
c = Aws::S3::Client.new(opts)
assert("credential readers", creds.set? && creds.access_key_id == "alder" && creds.session_token == "session/+")
assert("credential display", !creds.inspect.include?(creds.secret_access_key) && !creds.inspect.include?("session/+"))
assert("client display", !c.inspect.include?(creds.secret_access_key))
key = "logs/a b+é/%2B/*~//"
path = "/logs/a%20b%2B%C3%A9/%252B/%2A~//"
assert("virtual host", c.object_address("orchard", key) == "https://orchard.s3.eu-west-2.amazonaws.com" + path)
assert("TLS wildcard labels", c.object_address("orchard.blue", key) == "https://s3.eu-west-2.amazonaws.com/orchard.blue" + path)
east = Aws::S3::Client.new(**opts.merge(region: "us-east-1", force_path_style: true))
assert("forced path style", east.object_address("orchard", key) == "https://s3.amazonaws.com/orchard" + path)
china = Aws::S3::Client.new(**opts.merge(region: "cn-north-1"))
assert("China region", china.object_address("orchard") == "https://orchard.s3.cn-north-1.amazonaws.com.cn/")
global = Aws::S3::Client.new(**opts.merge(region: "aws-global"))
assert("global signing region", global.signer.region == "us-east-1")
{"us-isob-east-1" => "sc2s.sgov.gov", "eu-isoe-west-1" => "cloud.adc-e.uk", "us-isof-south-1" => "csp.hci.ic.gov",
 "us-iso-east-1" => "c2s.ic.gov", "eusc-de-east-1" => "amazonaws.eu"}.each do |region, suffix|
  regional = Aws::S3::Client.new(**opts.merge(region: region))
  assert("partition suffix", regional.object_address("orchard") == "https://orchard.s3.#{region}.#{suffix}/")
end
local = Aws::S3::Client.new(**opts.merge(endpoint: "http://localhost:9100/storage/"))
assert("custom endpoint base path", local.object_address("orchard", key) == "http://localhost:9100/storage/orchard" + path)

presigner = Aws::S3::Presigner.new({client: local})
signed = presigner.presigned_url(:get_object, {bucket: "orchard", key: key, time: Time.utc(2021)})
assert("session token in presign", signed.include?("X-Amz-Security-Token=session%2F%2B"))
assert("default presign expiration", signed.include?("X-Amz-Expires=900"))
[0, 604801, 1.25].each do |expires|
  begin
    presigner.presigned_url(:get_object, bucket: "orchard", key: key, expires_in: expires)
    raise "invalid expiry accepted"
  rescue ArgumentError
  end
end
pairs = [["x-", "last"], ["x", "b"], ["x", "a"]]
assert("SigV4 parameter name and value ordering", Aws::S3::Signer.query(pairs, true) == "x=a&x=b&x-=last")

begin
  local.head_object(bucket: "orchard", key: key, unknown: "value")
  raise "unknown option accepted"
rescue ArgumentError
end
begin
  Aws::S3::Client.new(**opts.merge(max_attempts: 0))
  raise "zero attempts accepted"
rescue ArgumentError
end

puts "Client configuration, addressing and signing options passed"
