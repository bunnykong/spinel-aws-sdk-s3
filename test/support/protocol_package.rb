# frozen_string_literal: true

require "aws-sdk-s3"
require_relative "protocol_cases"

def client(attempts)
  Aws::S3::Client.new(endpoint: ProtocolCases.endpoint, region: "eu-west-2", force_path_style: true,
                      request_checksum_calculation: "when_required", response_checksum_validation: "when_required",
                      access_key_id: "fixture", secret_access_key: "fixture-secret",
                      max_attempts: attempts, retry_mode: "standard", follow_redirects: false)
end

ProtocolCases.common(client(1), client(3))
ProtocolCases.download_failures(client(1), ENV.fetch("S3_TEST_DIR"))
