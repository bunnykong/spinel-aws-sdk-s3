# frozen_string_literal: true

require_relative "../conformance/common"

def session_client(extra = {})
  peer_client("sessions", extra)
end

def head(client, key)
  client.head_object(bucket: "orchard", key: key).context.retries
end

def interrupted(client, key)
  client.get_object(bucket: "orchard", key: key) { |_chunk, _headers| raise "stopped" }
rescue StandardError => error
  error.class.name
end

def rejected(client, key)
  head(client, key)
rescue Seahorse::Client::NetworkingError => error
  error.original_error.class.name
rescue Aws::S3::Errors::ServiceError => error
  error.code
end

observe("defaults") do
  c = session_client
  a = head(c, "first")
  sleep 2.15 # Net::HTTP's own default is shorter than the SDK's.
  b = head(session_client, "second")
  [a, b, c.config.http_idle_timeout, c.config.http_continue_timeout]
end
observe("expiry") do
  c = session_client(http_idle_timeout: 0.4)
  head(c, "warm")
  head(c, "warm")
  sleep 0.55
  [head(c, "later"), head(c, "later")]
end
observe("closed") do
  c = session_client
  head(c, "close")
  head(c, "still-open")
  head(c, "silent")
  sleep 0.1
  [head(c, "again"), head(c, "again")]
end
observe("dropped") do
  c = session_client(max_attempts: 2)
  head(c, "before")
  [head(c, "drop-once"), head(c, "after")]
end
observe("no-retry") do
  c = session_client
  [rejected(c, "drop"), head(c, "final"), head(c, "final")]
end
observe("consumer") do
  c = session_client
  [interrupted(c, "callback"), head(c, "next"), head(c, "next")]
end
observe("service") do
  c = session_client
  [rejected(c, "denied"), head(c, "accepted")]
end
observe("options") do
  [head(session_client(http_open_timeout: 4), "open"), head(session_client(http_read_timeout: 4), "read"),
   head(session_client(http_continue_timeout: 4), "continue"), head(session_client, "normal")]
end
observe("upload") do
  c = session_client(http_continue_timeout: 0)
  c.put_object(bucket: "orchard", key: "immediate", body: "abc")
  d = session_client
  d.put_object(bucket: "orchard", key: "wait", body: "def")
  head(d, "after-upload")
end
observe("proxy") do
  proxy = ENV.fetch("S3_TEST_PROXY")
  c = session_client(http_proxy: proxy)
  d = session_client(http_proxy: URI.parse(proxy))
  e = session_client(http_proxy: proxy.sub("://", "://test%2Bname:local@"))
  [head(c, "proxied"), head(e, "auth"), head(d, "proxied"), head(session_client, "direct")]
end
observe("tls") do
  url = ENV.fetch("S3_TEST_TLS")
  ca = ENV.fetch("S3_TEST_CA")
  c = session_client(endpoint: url, ssl_ca_bundle: ca)
  d = session_client(endpoint: url, ssl_ca_bundle: ca + ".copy")
  [head(c, "one"), head(d, "other"), head(c, "back"),
   rejected(session_client(endpoint: url), "untrusted"), head(c, "trusted")]
end
observe("tunnel") do
  c = session_client(endpoint: ENV.fetch("S3_TEST_TLS"), ssl_ca_bundle: ENV.fetch("S3_TEST_CA"),
                     http_proxy: ENV.fetch("S3_TEST_PROXY").sub("://", "://test%2Bname:local@"))
  d = session_client(endpoint: ENV.fetch("S3_TEST_TLS"), http_proxy: ENV.fetch("S3_TEST_PROXY"), max_attempts: 2)
  [head(c, "tunnel"), rejected(d, "untrusted"), head(c, "tunnel")]
end
observe("clear") do
  c = session_client
  head(c, "old")
  Aws.empty_connection_pools!
  [head(c, "new"), head(c, "new")]
end
observe("ports") do
  c = session_client
  d = session_client(endpoint: ENV.fetch("S3_TEST_OTHER"))
  [head(c, "here"), head(d, "there"), head(c, "here"), head(d, "there")]
end
observe("timeout") do
  c = session_client(http_read_timeout: 0.2)
  head(c, "timed")
  [rejected(c, "stall"), head(c, "recovered"), head(c, "recovered")]
end
observe("stores") do
  url = ENV.fetch("S3_TEST_TLS")
  store = OpenSSL::X509::Store.new
  store.add_cert(OpenSSL::X509::Certificate.new(File.read(ENV.fetch("S3_TEST_CA"))))
  c = session_client(endpoint: url, ssl_ca_store: store)
  d = session_client(endpoint: url, ssl_ca_store: store)
  [head(c, "store"), head(d, "store"), rejected(session_client(endpoint: url), "untrusted"), head(c, "store")]
end
