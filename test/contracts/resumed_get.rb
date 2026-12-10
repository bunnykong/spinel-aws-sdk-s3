require_relative "../conformance/common"

params = {bucket: "bucket", key: "record"}
%w[stable changed conditional short wrongend badstart ignored three interrupted total unmatched missing own chunked chunkshort chunklong].each do |kind|
  %w[block file].each do |target|
    label = "integrity-#{kind}-#{target}"
    client = peer_client(label, {max_attempts: %w[three interrupted].include?(kind) ? 3 : 2})
    args = params.dup
    args[:if_match] = '"v1"' if kind == "conditional"
    args[:if_match] = '"v1", "another"' if kind == "own"
    path = File.join(ENV.fetch("S3_CASE_DIR"), label)
    args[:response_target] = path if target == "file"
    received = +""
    begin
      response = client.get_object(args) { |chunk, _headers| received << chunk }
      outcome = ["ok", response.context.http_response.status_code, response.etag]
    rescue StandardError => error
      outcome = ["error", error.class.name]
    end
    bytes = target == "file" ? File.binread(path) : received
    puts JSON.generate([label, outcome, bytes])
  end
end
