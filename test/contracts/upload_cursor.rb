require_relative "../conformance/common"
require "tempfile"
require_relative "../support/upload_stream"
params = {bucket: "bucket", key: "record"}
path = File.join(ENV.fetch("S3_CASE_DIR"), "cursor")
File.binwrite(path, "sample")

%w[file stringio tempfile].each do |type|
  %w[whole suffix suffix_default suffix_checksum suffix_optin noreply].each do |state|
    file = case type
           when "file" then File.open(path, "rb")
           when "stringio" then StringIO.new("sample")
           else
             tmp = Tempfile.new("cursor", ENV.fetch("S3_CASE_DIR"))
             tmp.binmode
             tmp.write("sample")
             tmp.rewind
             tmp
           end
    begin
      label = "upload-#{state}-#{type}"
      file.seek(2) if state.start_with?("suffix")
      args = params.merge(body: file)
      args[:content_length] = 4 if state == "suffix"
      args[:checksum_algorithm] = "SHA256" if state == "suffix_checksum"
      settings = {http_read_timeout: 0.5, max_attempts: 1}
      settings[:request_checksum_calculation] = "when_supported" if state == "suffix_optin"
      result = begin
        client = peer_client(label, settings)
        ["ok", client.put_object(args).etag]
      rescue StandardError => error
        ["error", error.class.name, error.is_a?(Seahorse::Client::NetworkingError) ? error.original_error.class.name : nil]
      end
      puts JSON.generate([label, result, file.pos, file.read])
    ensure
      if type == "tempfile"
        file.close!
      else
        file.close
      end
    end
  end
end

%w[zero offset].each do |position|
  label = "upload-adapter-" + position
  stream = SizedOrchardStream.new
  stream.read(2) if position == "offset"
  observe(label) do
    result = peer_client(label, request_checksum_calculation: "when_supported").put_object(params.merge(body: stream))
    [result.etag, stream.pos]
  end
end

reader = SizedOrchardReader.new
reader.read(2)
observe("upload-without-position") do
  peer_client("upload-without-position", request_checksum_calculation: "when_required").put_object(params.merge(body: reader)).etag
end
