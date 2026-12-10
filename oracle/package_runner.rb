# frozen_string_literal: true

require "aws-sdk-s3"
require_relative "scenarios"

module ScenarioClient
  def self.make(endpoint, ca, secret = ENV.fetch("AWS_SECRET_ACCESS_KEY"), read_timeout: 60)
    Scenarios.loopback!(endpoint)
    Aws::S3::Client.new(region: "us-east-1", endpoint: endpoint, force_path_style: true,
                        request_checksum_calculation: "when_required", response_checksum_validation: "when_required",
                        retry_mode: "standard",
                        max_attempts: 1, http_read_timeout: read_timeout, ssl_ca_bundle: ca, follow_redirects: false,
                        credentials: Aws::Credentials.new(ENV.fetch("AWS_ACCESS_KEY_ID"), secret))
  end
end

Scenarios.run(ARGV.fetch(0), ScenarioClient.make(ENV.fetch("S3_ENDPOINT"), ENV.fetch("AWS_CA_BUNDLE")))
