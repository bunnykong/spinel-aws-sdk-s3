# frozen_string_literal: true

require_relative "lab"
require_relative "versions"
require "json"
require "base64"

module Comparison
  ROOT = File.expand_path("..", __dir__)
  OPS = Dir[File.join(__dir__, "scenarios", "*.rb")].map { |f| File.basename(f, ".rb") }.sort

  def self.client(env)
    Aws::S3::Client.new(region: "us-east-1", endpoint: env.fetch("S3_ENDPOINT"), force_path_style: true,
                        credentials: Aws::Credentials.new(env.fetch("AWS_ACCESS_KEY_ID"), env.fetch("AWS_SECRET_ACCESS_KEY")),
                        ssl_ca_bundle: env.fetch("AWS_CA_BUNDLE"), retry_mode: "standard", max_attempts: 1,
                        request_checksum_calculation: "when_required", response_checksum_validation: "when_required")
  end

  def self.seed(env, c, operations)
    bucket = "willow-archive"
    env["S3_BUCKET"] = bucket
    c.create_bucket(bucket: bucket)
    c.put_bucket_versioning(bucket: bucket, versioning_configuration: {status: "Enabled"})
    bytes = (0..255).to_a.pack("C*") * 4
    key = "records/draft + é.bin"
    c.put_object(bucket: bucket, key: key, body: "old")
    obj = c.put_object(bucket: bucket, key: key, body: bytes, content_type: "application/x-quartz",
                       metadata: {"colour" => "indigo"}, checksum_sha256: Base64.strict_encode64(OpenSSL::Digest::SHA256.digest(bytes)))
    env["S3_ETAG"] = obj.etag
    env["S3_VERSION"] = obj.version_id
    %w[amber jade zircon].each { |k| c.put_object(bucket: bucket, key: "listing/#{k} + é", body: k) }
    if operations.include?("list_object_versions")
      history = "history/extra + é"
      %w[first second].each { |body| c.put_object(bucket: bucket, key: history, body: body) }
      c.delete_object(bucket: bucket, key: history)
      c.put_object(bucket: bucket, key: "history/zircon", body: "third")
    end
    if operations.include?("get_object_tagging")
      tagged = c.put_object(bucket: bucket, key: "fixtures/tagged", body: "past", tagging: "river=blue")
      c.put_object(bucket: bucket, key: "fixtures/tagged", body: "latest", tagging: "river=green")
      env["S3_TAG_VERSION"] = tagged.version_id
    end
    if operations.include?("get_object_attributes") || operations.include?("head_object")
      name = "fixtures/multipart"
      id = c.create_multipart_upload(bucket: bucket, key: name, checksum_algorithm: "SHA256").upload_id
      parts = [bytes * 5120, bytes].each_with_index.map do |body, i|
        part = c.upload_part(bucket: bucket, key: name, upload_id: id, part_number: i + 1, body: body, checksum_algorithm: "SHA256")
        {etag: part.etag, checksum_sha256: part.checksum_sha256, part_number: i + 1}
      end
      c.complete_multipart_upload(bucket: bucket, key: name, upload_id: id, multipart_upload: {parts: parts})
    end
    if operations.any? { |op| op.start_with?("presigned") }
      env["S3_PRESIGN_UPLOAD"] = c.create_multipart_upload(bucket: bucket, key: "writes/presigned-parts").upload_id
    end
    if operations.include?("stream_get")
      path = File.join(env.fetch("S3_DIR"), "stream.bin")
      block = bytes * 1024
      File.open(path, "wb") { |f| 200.times { f.write(block) } }
      env["S3_STREAM_SHA"] = OpenSSL::Digest::SHA256.file(path).hexdigest
      File.open(path, "rb") { |io| c.put_object(bucket: bucket, key: "fixtures/stream", body: io) }
    end
    path = File.join(env.fetch("S3_DIR"), "twenty.bin")
    File.open(path, "wb") { |f| 320.times { f.write(bytes * 64) } }
    File.open(path, "rb") { |io| c.put_object(bucket: bucket, key: "fixtures/twenty", body: io) }
  end

  def self.capture(env, command, memory_label = nil)
    out, err, status = Open3.capture3(env, *command)
    unless status.success?
      message = err.lines.grep(/error|failed|undefined|invalid|mismatch|expected|exception|refused|unsupported|uninitialized/i).first(3)
      detail = message.join.strip[0, 900]
      [env["AWS_ACCESS_KEY_ID"], env["AWS_SECRET_ACCESS_KEY"]].compact.each { |s| detail = detail.gsub(s, "[redacted]") }
      raise "#{File.basename(command[-2])} #{command.last} exit #{status.exitstatus || status.termsig}: #{detail}"
    end
    if memory_label
      measurement = err[/peak_rss_bytes=\d+/]
      raise "missing peak RSS for #{memory_label}" unless measurement
      warn "stream_get #{memory_label} #{measurement}"
    end
    out
  end

  def self.run(operations)
    unknown = operations - OPS
    raise "unknown scenarios: #{unknown.join(', ')}" unless unknown.empty?
    Dir.mktmpdir("s3pkg-build-") do |dir|
      bin = File.join(dir, "scenarios")
      runner = File.join(__dir__, "package_runner.rb")
      capture({}, [ENV.fetch("SPINEL", "spinel"), "-I" + ROOT, runner, "-o", bin])
      MinioLab.with_server do |env|
        c = client(env)
        seed(env, c, operations)
        commands = {"gem" => [RbConfig.ruby, File.join(__dir__, "gem_runner.rb")],
                    "package-cruby" => [RbConfig.ruby, "-I" + ROOT, runner], "spinel" => [bin]}
        failures = []
        operations.each do |op|
          begin
            rows = commands.map do |mode, command|
              c.delete_object(bucket: env.fetch("S3_BUCKET"), key: "writes/bytes") if op == "put_object"
              run = command + [op]
              run = ["python3", File.join(__dir__, "peak_rss.py")] + run if op == "stream_get"
              output = capture(env, run, op == "stream_get" ? mode : nil)
              raise "empty scenario output" if output.empty?
              output.lines.map { |line| JSON.parse(line) }
            end
            unless rows[0] == rows[1] && rows[0] == rows[2]
              index = (0...rows.map(&:length).max).find { |i| rows.map { |r| r[i] }.uniq.size > 1 }
              raise "row #{index} differs: #{rows.map { |r| r[index] }.inspect[0, 1200]}"
            end
            puts "#{op} PASS (gem, CRuby, native; #{rows.first.size} observations)"
          rescue StandardError => e
            warn "#{op} FAIL #{e.message}"
            failures << op
          end
        end
        raise "failed scenarios: #{failures.join(', ')}" unless failures.empty?
      end
    end
  end
end

Comparison.run(ARGV.empty? ? Comparison::OPS : ARGV) if $PROGRAM_NAME == __FILE__
