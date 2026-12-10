# frozen_string_literal: true

require "open3"
require "tmpdir"
require "json"

def read_output(*command)
  out, err, ok = Open3.capture3(*command)
  raise "#{File.basename(command.first)}: #{err.lines.first(4).join}" unless ok.success?
  out
end

Dir.mktmpdir("s3pkg-signing-") do |dir|
  root = File.expand_path("..", __dir__)
  runner = File.join(__dir__, "package_signatures.rb")
  bin = File.join(dir, "signing")
  read_output(ENV.fetch("SPINEL", "spinel"), "-I" + root, runner, "-o", bin)
  gem_rows = read_output(RbConfig.ruby, File.join(__dir__, "gem_signatures.rb")).lines.map { |line| JSON.parse(line) }
  [[RbConfig.ruby, "-I" + root, runner], [bin]].each do |command|
    rows = read_output(*command).lines.map { |line| JSON.parse(line) }
    raise "signature count differs" unless rows.size == gem_rows.size && !rows.empty?
    rows.zip(gem_rows).each do |actual, expected|
      next if actual == expected
      raise "#{actual[0]}: expected #{expected[1][0].inspect}, got #{actual[1][0].inspect}; URL or signature may also differ"
    end
  end
  puts "#{gem_rows.size} canonical requests, strings to sign and signatures match on CRuby and Spinel"
end
