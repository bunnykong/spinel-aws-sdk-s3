require_relative "../conformance/common"
%w[legacy standard adaptive env-off].each do |label|
  saved = ENV["AWS_CORRECT_CLOCK_SKEW"]
  ENV["AWS_CORRECT_CLOCK_SKEW"] = "false" if label == "env-off"
  begin
    mode = label == "env-off" ? "standard" : label
    c = peer_client("skew-#{label}", {retry_mode: mode, max_attempts: 2, retry_limit: 1})
    observe("skew-#{label}") { c.get_object(bucket: "bucket", key: "now").body.read }
  ensure
    saved.nil? ? ENV.delete("AWS_CORRECT_CLOCK_SKEW") : ENV["AWS_CORRECT_CLOCK_SKEW"] = saved
  end
end
