# frozen_string_literal: true

require_relative "versions"
require_relative "../test/support/protocol_cases"

def client(attempts)
  Aws::S3::Client.new(endpoint: ProtocolCases.endpoint, region: "eu-west-2", force_path_style: true,
                      credentials: Aws::Credentials.new("fixture", "fixture-secret"), follow_redirects: false,
                      retry_mode: "standard", max_attempts: attempts, request_checksum_calculation: "when_required",
                      response_checksum_validation: "when_required")
end

ProtocolCases.common(client(1), client(3))
ProtocolCases.download_failures(client(1), ENV.fetch("S3_TEST_DIR"))
