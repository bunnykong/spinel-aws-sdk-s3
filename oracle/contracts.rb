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
    when "upload-without-position" then [label, "error", "ArgumentError"]
    when "body-to-other-origin", "body-to-other-port", "body-to-other-scheme", "batch-body-redirect"
      [label, ["error", "ArgumentError"], [["first.invalid", true, true]]]
    when "redirect-body-same" then [label, "ok", '"redirected"']
    when "response-pager" then [label, "error", "NoMethodError"]
    when /\Avalidator-/ then [label, ["error", "Seahorse::Client::NetworkingError"], "ABCD"]
    when "count-block", "count-block-no-page-fetch" then runtime == "native" ? [label, "error", "NoMethodError"] : row
    when "checksum-checked-name" then [label, "ok", "CRC32C"]
    when "checksum-checked-crc64" then [label, "ok", "CRC64NVME"]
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
          match = runtime == "gem" ? caller_value : '"v1"'
          check.call(header["if-match"] == match, "wrong validator on #{label}")
        end
      end
    when "transfer_outcomes"
      groups.each do |label, calls|
        if label.start_with?("validator-") && runtime != "gem"
          tagged = label.include?("-with-etag-")
          check.call(calls.size == (tagged ? 2 : 1), "attempts for #{label}")
          check.call(calls.last["headers"]["if-match"] == '"old"', "unbound retry for #{label}") if tagged
        elsif label.start_with?("sink-descriptor")
          check.call(calls.size == 1, "retried #{label}")
        end
      end
    when "response_members"
      pages = groups.fetch("page-surface")
      check.call(pages.size == 2 && pages.none? { |call| call["route"].include?("continuation-token") },
                 "implicit pagination while counting response fields")
    when "io_target"
      check.call(requests.size == 1, "retried a descriptor without truncate")
    when "shapes"
      check.call(!groups.key?("surface-delete"), "sent an invalid typed delete")
      xml = groups.fetch("surface-typed-valid").first.fetch("xml")
      check.call(xml.include?("<Object><Key>record</Key><VersionId>one</VersionId></Object>"), "typed request changed the delete XML")
    when "expect_continue"
      check.call(requests.map { |r| r["label"] }.sort == %w[precondition-adapter precondition-file], "precondition requests")
      check.call(requests.all? { |r| r.values_at("advertised", "expect", "bytes") == [6, "100-continue", 0] }, "Expect and body")
    when "upload_cursor"
      check.call(groups.key?("upload-without-position") == (runtime == "gem"), "positioned adapter request")
      if runtime != "gem"
        check.call(groups.keys.none? { |k| k.match?(/\Aupload-suffix(?:_default)?-/) }, "sent a refused offset")
      end
      requests.each do |r|
        next if runtime == "gem" && r["label"].match?(/\Aupload-suffix(?:_default)?-(file|tempfile)\z/)
        if r["label"].start_with?("upload-adapter-")
          check.call(r["headers"]["x-amz-checksum-crc32"] == "8Qt2ww==", "adapter checksum")
        end
        check.call(r["bytes"] == 6 && r["sha256"] == Digest::SHA256.hexdigest("sample"), "upload bytes for #{r['label']}")
      end
    when "response"
      upload = groups.fetch("redirect-landed").find { |r| r["method"] == "PUT" }
      check.call(upload && upload["bytes"] == (runtime == "gem" ? 0 : 6), "redirected PUT payload")
      check.call(groups.fetch("target-can-rewind").size == 1, "retried a non-truncatable target")
    when "checksums"
      %w[upload-default-0 upload-default-1 upload-default-part limits-batch limits-tags].each do |label|
        call = groups.fetch(label).first
        bytes = call["xml"] || "123456789"
        fields = call.fetch("headers")
        check.call(fields["x-amz-sdk-checksum-algorithm"] == "CRC32" &&
                   fields["x-amz-checksum-crc32"] == Base64.strict_encode64([Zlib.crc32(bytes)].pack("N")),
                   "stored or request checksum for #{label}")
      end
      part = groups.fetch("upload-required-part").first.fetch("headers")
      check.call(part.keys.none? { |key| key.include?("checksum") }, "unexpected optional checksum on UploadPart")
      fields = groups.fetch("upload-limit-sha256").first["headers"]
      check.call(fields["x-amz-sdk-checksum-algorithm"] == "SHA256" &&
                 fields["x-amz-checksum-sha256"] == Base64.strict_encode64(Digest::SHA256.digest("123456789")), "lowercase checksum")
    when "clock_skew"
      check.call(groups.values.all? { |calls| calls.size == 2 }, "clock retry count")
    end
  end

  def self.capture(suite, command, runtime, extra_env = {})
    env = Conformance.environment.merge(extra_env)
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
        if oracle && ENV["S3_CRT_RUBYLIB"] && %w[checksums response_members].include?(suite)
          load_path = [ENV["S3_CRT_RUBYLIB"], ENV["RUBYLIB"]].compact.join(File::PATH_SEPARATOR)
          rows = capture(suite, commands.fetch("gem"), "gem", {"RUBYLIB" => load_path})
          crc = rows.select { |row| row.first.match?(/\Achecksum-checked-|\Alimits-digest-(?:crc32c|crc64)-(?:good|bad)\z/) }
          expected_crc = answers.select { |row| crc.any? { |observed| observed.first == row.first } }
          raise "#{suite}: optional CRT checksum answers differ" unless crc.size == (suite == "checksums" ? 4 : 2) &&
            crc == expected_crc.map { |row| expected(row, "native") }
          puts "#{suite} with SDK CRT PASS (#{crc.size} checksum answers)"
        end
        puts "#{suite} PASS (#{answers.size} contract answers per client)"
      end
    end
  end
end

Contracts.run(ARGV.delete("--gem")) if $PROGRAM_NAME == __FILE__
