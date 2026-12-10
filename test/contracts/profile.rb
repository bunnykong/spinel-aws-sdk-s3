require "aws-sdk-s3"
require "json"

def signed_identity(signer)
  uri = URI.parse(signer.presigned_url(:get_object, bucket: "orchard", key: "note"))
  scope = URI.decode_www_form(uri.query).to_h.fetch("X-Amz-Credential").split("/")
  [uri.path, scope.first, scope[2]]
end

opts = {force_path_style: true}
label = ARGV[0]
case label
when "idle-timeout" then opts[:http_idle_timeout] = 2
when "nil endpoint" then opts[:endpoint] = nil
when "explicit with bad section"
  opts.merge!(region: "us-east-1", endpoint: "http://127.0.0.1:9205/option", credentials: Aws::Credentials.new("option", "invented"))
when "higher constructor setting" then opts[:defaults_mode] = "standard"
when "explicit profile" then opts[:profile] = "orchard"
when "explicit keys"
  opts.merge!(profile: "orchard", access_key_id: "argument", secret_access_key: "invented", session_token: "arg-session")
when "explicit endpoint" then opts[:endpoint] = "http://127.0.0.1:9205/constructor"
when "explicit flags"
  opts.merge!(use_fips_endpoint: false, use_dualstack_endpoint: false, s3_us_east_1_regional_endpoint: "regional")
when "skip configured endpoints" then opts[:ignore_configured_endpoint_urls] = true
when "explicit profile provider" then opts[:profile] = "default"
when "regional symbol" then opts[:s3_us_east_1_regional_endpoint] = :regional
end
begin
  if label.start_with?("standalone presigner")
    signed = Aws::S3::Presigner.new.presigned_url(:get_object, bucket: "orchard", key: "note")
    uri = URI.parse(signed)
    query = URI.decode_www_form(uri.query).to_h
    scope = query.fetch("X-Amz-Credential").split("/")
    puts JSON.generate([uri.host, uri.port, uri.path, scope[0], scope[2], query["X-Amz-Security-Token"]])
    exit
  end
  client = Aws::S3::Client.new(opts)
  if label == "environment profile switched"
    first = signed_identity(Aws::S3::Presigner.new(client: client))
    ENV["AWS_PROFILE"] = "pear"
    current = Aws::S3::Client.new(opts)
    explicit = Aws::S3::Client.new(opts.merge(profile: "pear"))
    current_signature = signed_identity(Aws::S3::Presigner.new(client: current))
    explicit_signature = signed_identity(Aws::S3::Presigner.new(client: explicit))
    puts JSON.generate([first, current_signature, signed_identity(Aws::S3::Presigner.new), explicit_signature,
                        current.config.correct_clock_skew, explicit.config.correct_clock_skew])
    exit
  end
  if label == "shared files replaced"
    first = signed_identity(Aws::S3::Presigner.new(client: client))
    File.write(ENV.fetch("AWS_CONFIG_FILE"), "[default]\nregion=us-east-1\nendpoint_url=http://127.0.0.1:9222/replacement\n")
    File.write(ENV.fetch("AWS_SHARED_CREDENTIALS_FILE"), "[default]\naws_access_key_id=pear\naws_secret_access_key=invented\n")
    second = Aws::S3::Client.new(opts)
    puts JSON.generate([first, signed_identity(Aws::S3::Presigner.new(client: second)), signed_identity(Aws::S3::Presigner.new)])
    exit
  end
  cfg = client.config
  if (url = ENV["S3_PROFILE_ENDPOINT"])
    raise "profile fixture must be loopback" unless cfg.endpoint.to_s == url && cfg.endpoint.host == "127.0.0.1"
    args = {bucket: "orchard", key: "record"}
    value = case label
            when "automatic" then client.put_object(args.merge(body: "fixture")).etag
            when "empty-ca", "invalid-ca", "missing-ca", "idle-timeout" then client.head_object(args).content_length
            else client.get_object(args).body.read
            end
    puts JSON.generate(value)
    exit
  end
  if label.end_with?("policies")
    puts JSON.generate([cfg.retry_mode, cfg.max_attempts, cfg.request_checksum_calculation, cfg.response_checksum_validation, cfg.correct_clock_skew])
    exit
  end
  uri = URI(Aws::S3::Presigner.new(client: client).presigned_url(:get_object, bucket: "orchard", key: "note"))
  query = URI.decode_www_form(uri.query).to_h
  puts JSON.generate([cfg.region, cfg.endpoint.host, uri.host, uri.path, query.fetch("X-Amz-Credential").split("/").first,
                      query["X-Amz-Security-Token"], cfg.use_fips_endpoint, cfg.use_dualstack_endpoint,
                      cfg.s3_us_east_1_regional_endpoint])
rescue StandardError => e
  result = [e.class.name]
  result << e.original_error.class.name if e.is_a?(Seahorse::Client::NetworkingError)
  result << e.message if ["Aws::Errors::UnsupportedConfigurationError", "SelectedCredentialProvider"].include?(e.class.name)
  puts JSON.generate(result)
end
