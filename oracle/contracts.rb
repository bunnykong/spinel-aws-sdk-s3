# frozen_string_literal: true

require_relative "conformance"
require_relative "../test/contracts/peer"

module Contracts
  CASES = File.join(Conformance::ROOT, "test/contracts")
  SDK = JSON.parse(File.read(File.join(CASES, "sdk_answers.json")))

  # The SDK answers are captured independently with the pinned gem. Every
  # exception below has its own Limits entry and an exact expected value.
  def self.expected(row, runtime)
    return row if runtime == "gem"
    label = row.first
    case label
    when /\Aintegrity-(changed|short|wrongend|badstart|ignored|missing|total|unmatched|chunkshort|chunklong)-/
      [label, ["error", "Seahorse::Client::NetworkingError"], "ABCD"]
    when "integrity-interrupted-file" then [label, ["ok", 206, '"v1"'], "ABCDEFGH"]
    when /\Aupload-suffix(?:_default)?-/ then [label, ["error", "ArgumentError", nil], 2, "mple"]
    when "upload-noreply-file"
      runtime == "native" ? [label, row[1], 0, "sample"] : row
    when "precondition-cursor" then [label, "ok", [6, ""]]
    when "redirect-body-same" then [label, "ok", '"redirected"']
    when "response-pager" then [label, "error", "NoMethodError"]
    when "struct-json" then [label, "ok", true]
    when /\Alimits-digest-(crc32c|crc64)-bad/ then [label, "error", "Aws::Errors::ChecksumError"]
    when "unknown-provider-code" then [label, "ok", ["Aws::S3::Errors::ServiceError", "OrchardBusy", 409]]
    when /\Apresign-limit-/ then [label, "error", "ArgumentError"]
    else row
    end
  end

  def self.check_wire(suite, requests, runtime)
    groups = requests.group_by { |r| r.fetch("label") }
    check = ->(condition, description) { raise "#{suite} #{runtime}: #{description}" unless condition }
    case suite
    when "resumed_get"
      groups.each do |label, calls|
        caller_value = if label.include?("-own-")
                         '"v1", "another"'
                       elsif label.include?("-conditional-")
                         '"v1"'
                       end
        check.call(calls.first["headers"]["if-match"] == caller_value, "initial condition on #{label}")
        if runtime != "gem" && label.include?("-missing-")
          check.call(calls.size == 1, "retried without a validator")
          next
        end
        check.call(calls.size >= 2, "missing range retry for #{label}")
        calls.drop(1).each_with_index do |call, i|
          header = call.fetch("headers")
          pos = label.include?("-three-") && i > 0 ? 6 : 4
          check.call(header["range"] == "bytes=#{pos}-", "wrong range on #{label}")
          match = caller_value || (runtime == "gem" ? nil : '"v1"')
          check.call(header["if-match"] == match, "wrong validator on #{label}")
        end
      end
    when "io_target"
      check.call(requests.size == 1, "retried a descriptor without truncate")
    when "shapes"
      check.call(!groups.key?("surface-delete"), "sent an invalid typed delete")
      xml = groups.fetch("surface-typed-valid").first.fetch("xml")
      check.call(xml.include?("<Object><Key>record</Key><VersionId>one</VersionId></Object>"), "typed request changed the delete XML")
    when "expect_continue"
      row = requests.fetch(0)
      check.call(requests.size == 1 && row["advertised"] == 6, "precondition request")
      check.call([row["expect"], row["bytes"]] == (runtime == "gem" ? ["100-continue", 0] : [nil, 6]), "Expect and body")
    when "upload_cursor"
      if runtime != "gem"
        check.call(groups.keys.none? { |k| k.match?(/\Aupload-suffix(?:_default)?-/) }, "sent a refused offset")
      end
      requests.each do |r|
        next if runtime == "gem" && r["label"].match?(/\Aupload-suffix(?:_default)?-(file|tempfile)\z/)
        check.call(r["bytes"] == 6 && r["sha256"] == Digest::SHA256.hexdigest("sample"), "upload bytes for #{r['label']}")
      end
    when "response"
      upload = groups.fetch("redirect-landed").find { |r| r["method"] == "PUT" }
      check.call(upload && upload["bytes"] == (runtime == "gem" ? 0 : 6), "redirected PUT payload")
      check.call(groups.fetch("target-can-rewind").size == 1, "retried a non-truncatable target")
    when "checksums"
      fields = groups.fetch("upload-limit-sha256").first["headers"]
      check.call(fields["x-amz-sdk-checksum-algorithm"] == "SHA256" &&
                 fields["x-amz-checksum-sha256"] == Base64.strict_encode64(Digest::SHA256.digest("123456789")), "lowercase checksum")
    when "clock_skew"
      check.call(groups.values.all? { |calls| calls.size == 2 }, "clock retry count")
    end
  end

  def self.capture(suite, command, runtime)
    env = Conformance.environment
    Dir.mktmpdir("s3pkg-contract-") do |dir|
      env["S3_CASE_DIR"] = dir
      unless suite == "redirects"
        peer = suite == "expect_continue" ? PreconditionPeer.new : ContractPeer.new
        env["S3_CASE_ENDPOINT"] = peer.endpoint
      end
      begin
        output, err, status = Open3.capture3(env, *command)
        raise "#{suite} #{runtime} failed: #{err.lines.first(3).join}" unless status.success?
        rows = output.lines.map { |l| JSON.parse(l) }
      ensure
        peer&.close
      end
      check_wire(suite, peer.requests, runtime) if peer
      rows
    end
  end

  def self.run(oracle)
    ruby = ENV.fetch("RUBY", RbConfig.ruby)
    Dir.mktmpdir("s3pkg-contract-bin-") do |dir|
      SDK.each do |suite, answers|
        src = File.join(CASES, suite + ".rb")
        bin = File.join(dir, suite)
        Conformance.compile(src, bin)
        commands = {"ruby" => [ruby, "-I" + Conformance::ROOT, src], "native" => [bin]}
        commands["gem"] = [ruby, "-r" + File.join(__dir__, "versions"), src] if oracle
        commands.each do |mode, cmd|
          actual = capture(suite, cmd, mode)
          wanted = answers.map { |row| expected(row, mode) }
          unless wanted == actual
            i = (0...[wanted.size, actual.size].max).find { |n| wanted[n] != actual[n] }
            raise "#{suite} #{mode} row #{i}: expected #{wanted[i].inspect}, received #{actual[i].inspect}"
          end
        end
        puts "#{suite} PASS (#{answers.size} contract answers per client)"
      end
    end
  end
end

Contracts.run(ARGV.delete("--gem")) if $PROGRAM_NAME == __FILE__
