require "aws-sdk-s3"
require "json"

opts = {force_path_style: true}
case ARGV[0]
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
  client = Aws::S3::Client.new(opts)
  cfg = client.config
  uri = URI(Aws::S3::Presigner.new(client: client).presigned_url(:get_object, bucket: "orchard", key: "note"))
  query = URI.decode_www_form(uri.query).to_h
  puts JSON.generate([cfg.region, cfg.endpoint.host, uri.host, uri.path, query.fetch("X-Amz-Credential").split("/").first,
                      query["X-Amz-Security-Token"], cfg.use_fips_endpoint, cfg.use_dualstack_endpoint,
                      cfg.s3_us_east_1_regional_endpoint])
rescue ArgumentError => e
  puts JSON.generate([e.class.name, e.message])
end
