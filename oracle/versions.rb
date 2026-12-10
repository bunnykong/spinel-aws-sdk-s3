# frozen_string_literal: true

{"aws-sdk-s3" => "1.229.0", "aws-sdk-core" => "3.254.1", "aws-sdk-kms" => "1.130.0",
 "aws-sigv4" => "1.12.1", "aws-partitions" => "1.1253.0", "aws-eventstream" => "1.4.0",
 "jmespath" => "1.6.2", "rexml" => "3.4.4"}.each { |name, version| gem name, version }
require "aws-sdk-s3"
raise "the oracle requires CRuby 4.0.7" unless RUBY_ENGINE == "ruby" && RUBY_VERSION == "4.0.7"
