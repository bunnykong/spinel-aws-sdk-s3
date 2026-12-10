# frozen_string_literal: true

require_relative "versions"
require_relative "signing_cases"
require "json"
require "base64"

# The public presign API returns only the URL. Capture the intermediate values
# returned by the pinned signer's methods, leaving their implementation intact.
class RecordingGemSigner < Aws::Sigv4::Signer
  attr_reader :canonical, :signing_string

  private

  def canonical_request(*)
    @canonical = super
  end

  def string_to_sign(*)
    @signing_string = super
  end
end

client = Aws::S3::Client.new(region: SigningCases::REGION, endpoint: SigningCases::ENDPOINT, force_path_style: true,
                             credentials: SigningCases.credentials, stub_responses: true,
                             request_checksum_calculation: "when_required", response_checksum_validation: "when_required")
oracle = RecordingGemSigner.new(region: SigningCases::REGION, credentials: SigningCases.credentials,
                               service: "s3", normalize_path: false, uri_escape_path: false)
SigningCases.operations(client) do |name, response|
  request = response.context.http_request
  body = request.body&.read || ""
  headers = request.headers.to_h.reject do |k, _|
    %w[authorization user-agent expect content-length x-amz-date amz-sdk-invocation-id amz-sdk-request].include?(k.downcase)
  end
  # Both checksum representations are accepted by S3. Sign the required MD5
  # representation of the SDK's independently serialized XML for these APIs.
  if %w[delete_objects put_object_tagging].include?(name)
    headers.delete("x-amz-sdk-checksum-algorithm")
    headers.delete("x-amz-checksum-crc32")
    headers["content-md5"] = Base64.strict_encode64(OpenSSL::Digest::MD5.digest(body))
  end
  headers["x-amz-date"] = SigningCases::CLOCK.strftime("%Y%m%dT%H%M%SZ")
  sig = oracle.sign_request(http_method: request.http_method, url: request.endpoint, headers: headers, body: body)
  puts JSON.generate([name, [sig.canonical_request, sig.string_to_sign, sig.signature]])
end
SigningCases.presigns(Aws::S3::Presigner.new(client: client)) do |name, url, headers, type|
  uri = URI.parse(url)
  original = uri.query.split("&").reject { |pair| pair.start_with?("X-Amz-") }.join("&")
  uri.query = original.empty? ? nil : original
  signed_headers = headers.dup
  signed_headers["content-type"] = type if type
  signed = oracle.presign_url(http_method: name.end_with?("/get") ? "GET" : "PUT", url: uri, headers: signed_headers,
                              body_digest: "UNSIGNED-PAYLOAD", time: SigningCases::CLOCK, expires_in: 314).to_s
  raise "SDK presigner and SigV4 disagree on #{name}" unless signed == url
  puts JSON.generate([name, [oracle.canonical, oracle.signing_string, signed.split("X-Amz-Signature=").last], url, headers])
end
