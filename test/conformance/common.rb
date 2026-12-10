require "aws-sdk-s3"
require "json"
require "uri"
require "time"
require "stringio"
require "openssl"

def observe(label)
  value = yield
  puts JSON.generate([label, "ok", value])
rescue StandardError => e
  if e.is_a?(Aws::S3::Errors::ServiceError)
    puts JSON.generate([label, "error", e.class.name, e.code, e.context.http_response.status_code])
  elsif e.is_a?(Seahorse::Client::NetworkingError)
    puts JSON.generate([label, "error", e.class.name, e.original_error.class.name])
  else
    puts JSON.generate([label, "error", e.class.name])
  end
end

def options
  {region: "eu-west-2", access_key_id: "fixture", secret_access_key: "local-test-only",
   session_token: "token/+= space", retry_mode: "standard", max_attempts: 1}
end

def peer_client(label, extra = {})
  url = ENV.fetch("S3_CASE_ENDPOINT")
  raise "loopback only" unless URI.parse(url).hostname == "127.0.0.1"
  Aws::S3::Client.new(options.merge({endpoint: url + "/" + label, force_path_style: true}).merge(extra))
end
