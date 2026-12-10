# frozen_string_literal: true

require "open3"
require "tmpdir"
require "json"
require "digest"
require "base64"
require "zlib"
require_relative "../test/conformance/peer"

module Conformance
  ROOT = File.expand_path("..", __dir__)
  CASES = File.join(ROOT, "test/conformance")
  SUITES = %w[inputs readers sparse wire errors catalog values validation presign presign_inputs config
              streaming native_io retries checksums extended edges endpoints limits
              member_setters_1 member_setters_2 member_setters_3 member_setters_4].freeze

  def self.environment
    clear = ENV.keys.select { |k| k.start_with?("AWS_", "AMAZON_") || k.downcase.end_with?("_proxy") }.to_h { |k| [k, nil] }
    clear.merge("AWS_REGION" => "eu-west-2", "AWS_ACCESS_KEY_ID" => "fixture", "AWS_SECRET_ACCESS_KEY" => "local-test-only",
                "AWS_SESSION_TOKEN" => "token/+= space", "AWS_EC2_METADATA_DISABLED" => "true",
                "AWS_CONFIG_FILE" => File::NULL, "AWS_SHARED_CREDENTIALS_FILE" => File::NULL, "NO_PROXY" => "*",
                "AWS_REQUEST_CHECKSUM_CALCULATION" => "when_required", "AWS_RESPONSE_CHECKSUM_VALIDATION" => "when_required")
  end

  def self.compile(source, bin)
    out, ok = Open3.capture2e(ENV.fetch("SPINEL", "spinel"), "-I" + ROOT, source, "-o", bin)
    abort "#{File.basename(source)} compile failed: #{out.lines.last(4).join}" unless ok.success?
  end

  def self.capture(suite, command, verify)
    env = environment
    Dir.mktmpdir("s3pkg-case-") do |dir|
      env["S3_CASE_DIR"] = dir
      unless %w[presign presign_inputs endpoints].include?(suite)
        peer = ConformancePeer.new(tls_dir: suite == "inputs" ? dir : nil, stalled_tls: suite == "config",
                                   verify_signatures: verify && suite == "wire")
        env["S3_CASE_ENDPOINT"] = peer.endpoint
        env["S3_CASE_CLOSED"] = peer.closed_endpoint
        env["S3_CASE_STALLED_TLS"] = peer.stalled_endpoint
        env["AWS_CA_BUNDLE"] = peer.ca_file
      end
      begin
        out, err, ok = Open3.capture3(env, *command)
        raise "#{suite} call site failed: #{err.lines.first(4).join}" unless ok.success?
        rows = out.each_line.map { |line| JSON.parse(line) }
        raise "#{suite} missing or duplicate observations" if rows.empty? || rows.map(&:first).uniq.size != rows.size
        if suite == "limits" && peer.requests.any? { |r| r["label"] == "refused-upload" }
          raise "transmitted a refused upload"
        end
        if suite.start_with?("member_setters_")
          bad = rows.find { |row| row[1] != "ok" || row[2].last != true }
          raise "modeled setter or reflection failed: #{bad.inspect}" if bad
        end
        [rows, (peer ? peer.requests : []).map { |r| wire(r) }]
      ensure
        peer&.close
      end
    end
  end

  # Compare caller-visible parameters, including the bytes of every XML body.
  # Check each allowed checksum representation against the captured body before
  # comparing requests. The SDK can sign TLS uploads with UNSIGNED-PAYLOAD.
  def self.wire(row)
    if row.key?("signature_matches_gem")
      raise "#{row['label']}: invalid SigV4 signature or body digest" unless row["signature_matches_gem"] && row["payload_hash_matches"]
    end
    fields = row.fetch("headers").dup
    fields.delete("x-amz-date")
    fields.delete("expect")
    digest = fields.delete("x-amz-content-sha256")
    unless digest == "UNSIGNED-PAYLOAD" || digest == row.fetch("sha256") || row.fetch("label").start_with?("replay-")
      raise "#{row['label']}: signed length or digest differs from payload"
    end
    uri = URI.parse(row.fetch("route"))
    query = URI.decode_www_form(uri.query || "").sort
    if row["xml"] && (query.include?(["delete", ""]) || query.include?(["tagging", ""]))
      xml = row.fetch("xml")
      unless row.fetch("label").end_with?("--checksum_algorithm")
        if fields["x-amz-sdk-checksum-algorithm"] == "CRC32"
          expected = Base64.strict_encode64([Zlib.crc32(xml)].pack("N"))
          raise "invalid default XML CRC32" unless fields["x-amz-checksum-crc32"] == expected
        end
      end
    end
    [row.fetch("label"), row.fetch("attempt"), row.fetch("method"), uri.path, query, fields,
     row.fetch("credential_id"), row.fetch("bytes"), row.fetch("sha256")]
  end

  def self.check(suite, reference, actual, runtime)
    %w[answer request].each_with_index do |kind, i|
      expected, observed = reference[i], actual[i]
      next if expected == observed
      index = (0...[expected.size, observed.size].max).find { |n| expected[n] != observed[n] }
      label = (expected[index] || observed[index]).first
      raise "#{suite}/#{label} #{runtime} #{kind} differs at row #{index}: #{[expected[index], observed[index]].inspect[0, 1200]}"
    end
  end

  def self.run(suites, oracle)
    ruby = ENV.fetch("RUBY", RbConfig.ruby)
    Dir.mktmpdir("s3pkg-conformance-") do |dir|
      suites.each do |suite|
        raise ArgumentError, "unknown suite #{suite}" unless SUITES.include?(suite)
        src = File.join(CASES, suite + ".rb")
        bin = File.join(dir, suite)
        compile(src, bin)
        reference = capture(suite, [ruby, "-I" + ROOT, src], oracle)
        if oracle && suite != "limits"
          gem = capture(suite, [ruby, "-r" + File.join(__dir__, "versions"), src], true)
          check(suite, gem, reference, "CRuby")
        end
        check(suite, reference, capture(suite, [bin], oracle), "Spinel")
        puts "#{suite} PASS (#{reference.first.size} answers, #{reference.last.size} requests per client)"
      end
    end
  end
end

if $PROGRAM_NAME == __FILE__
  STDOUT.sync = true
  oracle = ARGV.delete("--gem")
  Conformance.run(ARGV.empty? ? Conformance::SUITES : ARGV, oracle)
end
