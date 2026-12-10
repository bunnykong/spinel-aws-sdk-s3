module Scenarios
  def self.head_object(c)
    r = c.head_object(bucket: bucket, key: key, version_id: version, if_match: etag, checksum_mode: "ENABLED")
    row("head", fields(r))
    row("part", fields(c.head_object(bucket: bucket, key: key, part_number: 1)))
    row("multipart head", fields(c.head_object(bucket: bucket, key: "fixtures/multipart", part_number: 2, checksum_mode: "ENABLED")))
    refused = ScenarioClient.make(ENV.fetch("S3_ENDPOINT"), ENV.fetch("AWS_CA_BUNDLE"), "incorrect-fixture-secret")
    failure("Forbidden") { refused.head_object(bucket: bucket, key: key) }
    failure("NotFound") { c.head_object(bucket: bucket, key: "absent") }
    failure("PreconditionFailed") { c.head_object(bucket: bucket, key: key, if_match: '"other"') }
  end
end
