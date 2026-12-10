# frozen_string_literal: true

require_relative "versions"
require_relative "lab"
require_relative "conformance"

Dir.mktmpdir("s3pkg-storage-") do |dir|
  source = File.join(Conformance::CASES, "minio_calls.rb")
  bin = File.join(dir, "client")
  Conformance.compile(source, bin)
  ruby = ENV.fetch("RUBY", RbConfig.ruby)
  MinioLab.with_server do |env|
    env = Conformance.environment.merge(env)
    admin = Aws::S3::Client.new(region: "us-east-1", endpoint: env.fetch("S3_ENDPOINT"), force_path_style: true,
                                ssl_ca_bundle: env.fetch("AWS_CA_BUNDLE"), retry_mode: "standard", max_attempts: 1,
                                credentials: Aws::Credentials.new(env.fetch("AWS_ACCESS_KEY_ID"), env.fetch("AWS_SECRET_ACCESS_KEY")))
    reference = nil
    [[ruby, "-r" + File.join(__dir__, "versions"), source], [ruby, "-I" + Conformance::ROOT, source], [bin]].each_with_index do |cmd, i|
      bucket = "s3pkg-callsite-#{i}"
      admin.create_bucket(bucket: bucket)
      admin.put_object(bucket: bucket, key: "before-versioning", body: "unversioned")
      admin.put_bucket_versioning(bucket: bucket, versioning_configuration: {status: "Enabled"})
      out, err, ok = Open3.capture3(env.merge("S3_CASE_BUCKET" => bucket), *cmd)
      abort "MinIO call site failed: #{err.lines.first(4).join}" unless ok.success?
      rows = out.lines.map { |line| JSON.parse(line) }
      abort "incomplete MinIO storage cases" unless rows.size == 19
      stored = rows.find { |row| row.first == "stored-default-checksum" }
      raise "default checksum was not stored and validated" unless stored && stored[1] == "ok" && stored[2][0, 3] == [{"hue"=>"green"}, true, "CRC32"]
      # MinIO adds its own error code. The static fallback must preserve its
      # code and HTTP status. All other rows compare without substitutions.
      expected = ["roundtrip/3", "error", "Aws::S3::Errors::XMinioInvalidObjectName", "XMinioInvalidObjectName", 400]
      index = rows.index { |row| row.first == expected.first }
      expected[2] = "Aws::S3::Errors::ServiceError" if i > 0
      raise "wrong provider exception: #{rows[index].inspect}" unless rows[index] == expected
      rows[index] = rows[index].values_at(0, 1, 3, 4)
      %w[whole offset].each do |kind|
        actual = rows.assoc("read-adapter-" + kind)
        raise "incomplete adapter upload" unless actual.drop(1) == ["ok", ["sample", 6, "8Qt2ww==", "8Qt2ww==", {"color"=>"green"}]]
      end
      missing = rows.assoc("read-adapter-unsized").drop(1)
      raise "unsized upload created an object" unless missing == ["error", "Aws::S3::Errors::NotFound", "NotFound", 404]
      refused = rows.assoc("put-adapter-unsized")
      error = i.zero? ? ["Aws::S3::Errors::MissingContentLength", "MissingContentLength", 411] : ["ArgumentError"]
      raise "unexpected unsized upload result" unless refused.drop(1) == ["error", *error]
      rows.delete(refused)
      reference ||= rows
      Conformance.check("storage", [reference, []], [rows, []], cmd.first)
    end
    puts "Storage call sites PASS (19 gem/CRuby/native answers, including the provider-error fallback)"
  end
end
