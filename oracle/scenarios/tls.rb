module Scenarios
  def self.tls(c)
    row("trusted", [status(c.head_object(bucket: bucket, key: key))])
    endpoint = ENV.fetch("S3_ENDPOINT")
    [[endpoint, ENV.fetch("S3_UNKNOWN_CA")], [endpoint.sub("localhost", "127.0.0.1"), ENV.fetch("AWS_CA_BUNDLE")]].each do |pair|
      error = nil
      begin
        ScenarioClient.make(pair[0], pair[1]).head_object(bucket: bucket, key: key)
      rescue Seahorse::Client::NetworkingError => e
        error = e.message.downcase
      end
      check("TLS verification rejected peer", error && (error.include?("certificat") || error.include?("hostname")))
      row("rejected", ["Seahorse::Client::NetworkingError"])
    end
  end
end
