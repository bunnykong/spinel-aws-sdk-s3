require_relative "common"

url = ENV.fetch("S3_CASE_ENDPOINT")
raise "loopback required" unless URI.parse(url).hostname == "127.0.0.1"
base = {endpoint: url + "/bytes-cfg", force_path_style: true}
p = {bucket: "bucket", key: "object", time: Time.utc(2023, 6, 5, 4, 3, 2)}
def scoped_keys(client, args)
  url = Aws::S3::Presigner.new(client: client).presigned_url(:get_object, args.dup)
  query = URI.decode_www_form(URI.parse(url).query).to_h
  [query["X-Amz-Credential"], query["X-Amz-Security-Token"]]
end
[
  ["environment", {}],
  ["credentials", {credentials: Aws::Credentials.new("object-id", "local-test-only", "session-object/+=")}],
  ["keywords", {access_key_id: "keyword-id", secret_access_key: "local-test-only", session_token: "session-keyword/+="}],
  ["priority", {credentials: Aws::Credentials.new("object-id", "local-test-only", "object-session"),
                access_key_id: "keyword-id", secret_access_key: "local-test-only", session_token: "keyword-session"}],
  ["partial-id", {access_key_id: "keyword-id"}], ["partial-secret", {secret_access_key: "other"}],
  ["empty-creds", {credentials: Aws::Credentials.new("", "")}],
  ["region-explicit", {region: "us-west-2"}], ["aws-global", {region: "aws-global"}],
  ["uri-endpoint", {endpoint: URI.parse(url + "/bytes-uri")}]
].each do |name, cfg|
  observe("cfg/" + name) { scoped_keys(Aws::S3::Client.new(base.merge(cfg)), p) }
end
saved_region = ENV["AWS_REGION"]
ENV.delete("AWS_REGION")
ENV["AWS_DEFAULT_REGION"] = "eu-central-1"
observe("cfg/default-region") { scoped_keys(Aws::S3::Client.new(base), p) }
ENV.delete("AWS_DEFAULT_REGION")
observe("cfg/no-region") { Aws::S3::Client.new(base); "constructed" }
ENV["AWS_REGION"] = saved_region
id = ENV["AWS_ACCESS_KEY_ID"]
secret = ENV["AWS_SECRET_ACCESS_KEY"]
ENV.delete("AWS_ACCESS_KEY_ID")
ENV.delete("AWS_SECRET_ACCESS_KEY")
observe("cfg/no-creds-new") { Aws::S3::Client.new(base); "constructed" }
observe("cfg/no-creds-use") { scoped_keys(Aws::S3::Client.new(base), p) }
ENV["AWS_ACCESS_KEY_ID"] = id
ENV["AWS_SECRET_ACCESS_KEY"] = secret
["standard", "legacy", "adaptive", "unknown", :standard].each do |mode|
  observe("cfg/mode-" + mode.inspect) { Aws::S3::Client.new(base.merge(retry_mode: mode)); "constructed" }
end
[0, -1, "2", 1.5, 1, 3].each do |n|
  observe("cfg/attempts-" + n.inspect) { Aws::S3::Client.new(base.merge(max_attempts: n)); "constructed" }
end
observe("cfg/settings") do
  cfg = Aws::S3::Client.new(base.merge(max_attempts: 2, retry_mode: "standard", follow_redirects: false,
                                        http_open_timeout: 0.1, http_read_timeout: 0.2)).config
  [cfg.region, cfg.force_path_style, cfg.max_attempts, cfg.retry_mode, cfg.http_open_timeout, cfg.http_read_timeout, cfg.follow_redirects]
end
stalled = ENV.fetch("S3_CASE_STALLED_TLS")
raise "loopback required" unless URI.parse(stalled).hostname == "127.0.0.1"
start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
observe("cfg/open-timeout") do
  c = Aws::S3::Client.new(options.merge(endpoint: stalled, force_path_style: true, http_open_timeout: 0.12, http_read_timeout: 2))
  c.head_object(bucket: "bucket", key: "object")
  "success"
end
observe("cfg/open-before-peer-close") { Process.clock_gettime(Process::CLOCK_MONOTONIC) - start < 0.7 }
