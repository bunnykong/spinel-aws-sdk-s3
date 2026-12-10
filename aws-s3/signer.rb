# frozen_string_literal: true

require "uri"
require "openssl"

module Aws
  class Credentials
    attr_reader :access_key_id, :secret_access_key, :session_token, :account_id

    def initialize(access_key_id, secret_access_key, session_token = nil, account_id: nil)
      @access_key_id = access_key_id
      @secret_access_key = secret_access_key
      @session_token = session_token
      @account_id = account_id
    end

    def inspect = "#<Aws::Credentials access_key_id=#{@access_key_id.inspect}>"

    def set?
      !@access_key_id.to_s.empty? && !@secret_access_key.to_s.empty?
    end
  end

  module S3
    class Signer
      ALGORITHM = "AWS4-HMAC-SHA256"
      Signature = Struct.new(:canonical_request, :string_to_sign, :signature)
      attr_reader :region, :credentials

      def initialize(region, credentials)
        @region = region
        @credentials = credentials
      end

      def self.escape(value)
        URI.encode_www_form_component(value.to_s).gsub("+", "%20").gsub("*", "%2A").gsub("%7E", "~")
      end

      def self.query(pairs, canonical = false)
        encoded = pairs.map { |pair| [escape(pair[0]), escape(pair[1])] }
        encoded.sort! if canonical
        encoded.map { |pair| pair.join("=") }.join("&")
      end

      def scope(stamp)
        stamp[0, 8] + "/" + @region + "/s3/aws4_request"
      end

      def calculate(method, path, pairs, headers, payload_hash, stamp, raw_query = nil)
        names = headers.keys.sort
        lines = names.map { |name| name + ":" + headers.fetch(name).strip.gsub(/[ \t]+/, " ") }
        query = if raw_query
                  fields = raw_query.split("&").map { |field| field.include?("=") ? field : field + "=" }
                  fields.each_with_index.sort_by do |field, index|
                    name, value = field.split("=")
                    [name, value, index]
                  end.map(&:first).join("&")
                else
                  Signer.query(pairs, true)
                end
        canonical = [method, path, query, lines.join("\n") + "\n",
                     names.join(";"), payload_hash].join("\n")
        to_sign = [ALGORITHM, stamp, scope(stamp), OpenSSL::Digest::SHA256.hexdigest(canonical)].join("\n")
        key = "AWS4" + @credentials.secret_access_key
        [stamp[0, 8], @region, "s3", "aws4_request"].each { |part| key = OpenSSL::HMAC.digest("SHA256", key, part) }
        Signature.new(canonical, to_sign, OpenSSL::HMAC.hexdigest("SHA256", key, to_sign))
      end

      def authorize(method, path, pairs, headers, payload_hash, time, raw_query = nil)
        raise Aws::Errors::MissingCredentialsError, "missing credentials for signing" unless @credentials.set?
        stamp = time.getutc.strftime("%Y%m%dT%H%M%SZ")
        headers["x-amz-date"] = stamp
        headers["x-amz-content-sha256"] = payload_hash
        token = @credentials.session_token
        headers["x-amz-security-token"] = token if token
        sig = calculate(method, path, pairs, headers, payload_hash, stamp, raw_query)
        names = headers.keys.sort.join(";")
        headers["authorization"] = "#{ALGORITHM} Credential=#{@credentials.access_key_id}/#{scope(stamp)}, " \
                                   "SignedHeaders=#{names}, Signature=#{sig.signature}"
        sig
      end

      def presign(method, path, pairs, headers, expires, time)
        raise Aws::Sigv4::Errors::MissingCredentialsError, "missing credentials for presigning" unless @credentials.set?
        raise ArgumentError, "expires_in must be between 1 and 604800 seconds" unless expires.is_a?(Integer) && (1..604800).cover?(expires)
        stamp = time.getutc.strftime("%Y%m%dT%H%M%SZ")
        fields = [["X-Amz-Algorithm", ALGORITHM], ["X-Amz-Credential", @credentials.access_key_id + "/" + scope(stamp)],
                  ["X-Amz-Date", stamp], ["X-Amz-Expires", expires.to_s]]
        token = @credentials.session_token
        fields << ["X-Amz-Security-Token", token] if token
        fields << ["X-Amz-SignedHeaders", headers.keys.sort.join(";")]
        query = pairs + fields
        sig = calculate(method, path, query, headers, "UNSIGNED-PAYLOAD", stamp)
        Signer.query(query) + "&X-Amz-Signature=" + sig.signature
      end
    end
  end
end
