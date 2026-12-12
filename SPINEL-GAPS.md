# Spinel compatibility

These reductions ran on Spinel `faa18db1e4` and CRuby 4.0.7. Examples 1 through 9 are standalone Ruby programs. Example 10 generates its input on CRuby.

## 1. TLS keywords on Net::HTTP.start

For each of `ca_file`, `cert_store` and `verify_mode`, CRuby prints the option name and `Errno::ECONNREFUSED`
after reaching the closed loopback port. Spinel prints the option name and `ArgumentError`.
The transport configures TLS on a `Net::HTTP.new` instance before connecting.

```ruby
require 'net/http'
require 'openssl'
options = [{ca_file: 'ca.pem'}, {cert_store: OpenSSL::X509::Store.new}, {verify_mode: OpenSSL::SSL::VERIFY_PEER}]
options.each do |opts|
  begin
    Net::HTTP.start('127.0.0.1', 1, use_ssl: true, **opts) {}
  rescue StandardError => e
    puts "#{opts.keys.first} #{e.class}"
  end
end
```

## 2. REXML descendant paths

CRuby prints `SlowDown` and `constant`. Spinel prints `NotImplementedError` and `absent`. S3 result and error readers walk child elements from the document root.

```ruby
require 'rexml/document'
doc = REXML::Document.new('<Error><Code>SlowDown</Code></Error>')
begin
  puts doc.elements['//Code'].text
rescue NotImplementedError => e
  puts e.class
end
puts defined?(REXML::XPath) || 'absent'
```

## 3. Loading a CA file

CRuby prints `true` twice. Spinel prints `false` twice. The client loads each PEM certificate into an X.509 store using `add_cert`.

```ruby
require 'openssl'
require 'net/http'
h = Net::HTTP.new('localhost', 443)
p h.respond_to?(:ca_file=)
p OpenSSL::X509::Store.new.respond_to?(:add_file)
```

## 4. Truncated response bodies

CRuby prints `true` twice. Spinel prints `false` and `true`. The transport counts bytes against `Content-Length` on both runtimes and sets `max_retries` explicitly.

```ruby
require 'net/http'
h = Net::HTTP.new('localhost', 443)
p h.respond_to?(:ignore_eof=)
p h.respond_to?(:max_retries=)
```

## 5. Copying a byte range

CRuby prints `3`. The native binary exits with `NoMethodError` for `IO.copy_stream`. The upload signer hashes bounded chunks and rewinds before transmission.

```ruby
require 'tempfile'
Tempfile.create('range') do |src|
  src.write('abcdef')
  src.flush
  Tempfile.create('copy') do |dst|
    p IO.copy_stream(src, dst, 3, 1)
  end
end
```

## 6. File cursor after a streamed HTTP upload

The same six bytes reached a loopback peer on CRuby and Spinel. After the response arrived,
CRuby printed `[6, ""]` and Spinel printed `[0, "sample"]`. The fixture file contains `sample`.
`CURSOR_ENDPOINT` supplies the loopback peer's port. The transport reads bounded chunks and advances the caller's regular
file as each chunk is consumed. Retries rewind before sending.

```ruby
require "net/http"
File.open(ENV.fetch("CURSOR_FILE"), "rb") do |io|
  io.pread(io.size, 0)
  io.rewind
  request = Net::HTTP::Put.new("/bytes-cursor")
  request["content-length"] = io.size.to_s
  request.body_stream = io
  Net::HTTP.new("127.0.0.1", URI(ENV.fetch("CURSOR_ENDPOINT")).port, nil).request(request) { |r| r.read_body {} }
  p [io.pos, io.read]
end
```

Spinel also rejects subclasses of `File`. A ranged path download uses a managed wrapper around its
own file handle. The open, closed and removal states are exercised by the streaming tests.

## 7. File cursor when the peer closes before sending headers

The loopback peer reads the six-byte body and closes the connection. Both runtimes raise
`EOFError`. After a rewind, CRuby prints `[6, ""]` and the native binary prints `[0, "sample"]`.
The streaming payload keeps its own consumed-byte count. This lets it position a regular
file before a response arrives, including on this failure path.

```ruby
require "net/http"
File.open(ENV.fetch("CURSOR_FILE"), "rb") do |io|
  io.rewind
  req = Net::HTTP::Put.new("/upload-noreply-file/key")
  req["content-length"], req.body_stream = io.size.to_s, io
  http = Net::HTTP.new("127.0.0.1", URI(ENV.fetch("CURSOR_ENDPOINT")).port, nil)
  http.max_retries = 0
  http.request(req)
rescue EOFError
  p [io.pos, io.read]
end
```

## 8. JSON generation with an unrelated reflection override

The following program compiles with a warning at `packages/json/json.rb:686` that
`Kernel#respond_to?` can raise `NotImplementedError`. With no arguments, both runtimes print
`["sample"]`. The S3 response now gets its accessors from the operation's generated module.
Ordinary Ruby method lookup supplies its reflection.

```ruby
require "json"
class Receipt
  def respond_to?(name, all = false)
    self.class.public_method_defined?(name)
  end
end
def emit(value) = puts(JSON.generate([value]))
emit(ARGV.empty? ? :sample : Receipt.new)
```

## 9. Block count on an indexed response

CRuby 4.0.7 prints `[3, 3, 3]`. Spinel `faa18db1e4` prints `[3, 0, 0]`. After an
indexed assignment on a factory result, the compiler dispatches a block-form `count`
through Enumerable even though the returned object defines its own method.

```ruby
class Receipt
  def initialize
    @fields = {etag: "old", bucket: "orchard", key: "record"}
  end
  def count = @fields.size
  def each
    yield self
  end
  def []=(key, value)
    @fields[key] = value
  end
end
class Laboratory
  def head = Receipt.new
end
def client = Laboratory.new
def witness = yield
a = Receipt.new
b = Laboratory.new.head
c = client.head
p [a.count { false }, b.count { false }, c.count { false }]
witness { a[:etag] = "changed" }
witness { b[:etag] = "changed" }
witness { c[:etag] = "changed" }
```

The S3 response refuses an implicit walk from Spinel's Enumerable builtins in `each`.
This keeps the caller's block and the network untouched. Explicit enumeration uses
`each_page`, including the Enumerator returned by a blockless `each`. The workaround
leaves the application's Hash methods alone.

## 10. Large stack frame for a computed method name

The 227-pair setter check asks each of 16 responses about reader and writer names computed at runtime.
Spinel emits a large-stack-frame warning at each of the 16 sites. Keeping all setter calls and omitting
the computed-name checks gives zero warnings. A standalone program reproduces the
warning with ordinary Ruby accessors and one `respond_to?` call. The generated C tests the name
against the methods on each possible receiver class.

Run this example in a scratch directory. The generator takes the number of possible receiver classes.
The `Fiber` enables Spinel's stack-frame diagnostic.

```sh
ruby - 48 > lookup.rb <<'RUBY'
classes = (1..Integer(ARGV.fetch(0))).map { |i| "Row#{i}" }
fields = (1..96).map { |i| ":field#{i}" }.join(", ")
classes.each { |name| puts "class #{name}; attr_accessor #{fields}; end" }
puts "rows = [#{classes.map { |name| name + '.new' }.join(', ')}]"
puts 'Fiber.new { 1 }.resume'
puts 'row = rows[ARGV.size]'
puts 'field = ARGV.first || "field1="'
puts 'p row.respond_to?(field)'
RUBY
ruby lookup.rb
spinel lookup.rb -o lookup
./lookup
```

CRuby 4.0.7 and Spinel `faa18db1e4` both print `true`. On arm64 Darwin the 48-class native build
reports a 75,904-byte frame against a 65,536-byte limit. Eight classes give the same answer and compile
without a warning.

## 11. Saving a hash enumerator before editing the hash

```ruby
fields = {"first" => "1"}
saved = fields.enum_for(:each)
fields["first"] = "2"
fields["second"] = "3"
p [saved.to_a, saved.size]
```

CRuby 4.0.7 prints `[[["first", "2"], ["second", "3"]], nil]`.
Spinel `faa18db1e4` prints `[[["first", "1"]], 1]`. The temporary workaround in
`Headers#each` captures the hash in an `Enumerator.new` block and reads it when iteration starts.
Clearing the headers replaces the hash, so a saved enumerator retains the earlier entries.

## 12. TLS setup reads system roots even with an explicit store

Run in an empty directory on arm64 macOS. Each number is the mean CPU time in microseconds for
100 verified TLS starts against one loopback peer. Both clients pass the same explicit store on
every connection. Only the default file changes. The program needs no AWS account or package.

| Client | System default file | One test certificate |
| --- | ---: | ---: |
| CRuby 4.0.7 with YJIT | 383 | 383 |
| Spinel faa18db1e4 | 3502 | 319 |

In `packages/openssl/sp_openssl.c`, `sp_ssl_setup` calls `SSL_CTX_set_default_verify_paths`
before `SSL_CTX_set1_cert_store` replaces that store. CRuby uses the supplied store directly.
Caching a Ruby store cannot remove this cost on Spinel. Reusing a live session avoids a new handshake.
The one-certificate file is a test control only. Keep system trust settings unchanged in applications.

```sh
set -eu
cat > client.rb <<'RUBY'
require "net/http"
require "openssl"
store = OpenSSL::X509::Store.new
store.add_cert(OpenSSL::X509::Certificate.new(File.read("test.pem")))
total = 0.0
100.times do
  h = Net::HTTP.new("127.0.0.1", ARGV[0].to_i, nil)
  h.use_ssl = true
  h.verify_mode = OpenSSL::SSL::VERIFY_PEER
  h.cert_store = store
  t = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID)
  h.start
  total += Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - t
  h.finish
end
puts (total * 10_000).round
RUBY
"${SPINEL:-spinel}" client.rb -o client
ruby -ropenssl -rsocket - <<'RUBY'
ctx = OpenSSL::SSL::SSLContext.new
ctx.key = OpenSSL::PKey::RSA.new(2048)
cert = OpenSSL::X509::Certificate.new
cert.version, cert.serial = 2, 1
cert.subject = cert.issuer = OpenSSL::X509::Name.parse("/CN=loopback")
cert.public_key = ctx.key.public_key
cert.not_before, cert.not_after = Time.now - 60, Time.now + 600
cert.add_extension(OpenSSL::X509::ExtensionFactory.new.create_extension("subjectAltName", "IP:127.0.0.1"))
cert.sign(ctx.key, OpenSSL::Digest.new("SHA256"))
ctx.cert = cert
File.write("test.pem", cert.to_pem)
tcp = TCPServer.new("127.0.0.1", 0)
server = OpenSSL::SSL::SSLServer.new(tcp, ctx)
Thread.new { loop { server.accept.close } }
[["ruby","--yjit","client.rb"], ["./client"]].each do |cmd|
  [nil, "test.pem"].each do |file|
    abort unless system({"SSL_CERT_FILE"=>file}, *cmd, tcp.local_address.ip_port.to_s)
  end
end
RUBY
```

## 13. Proxies, continue timeouts and TLS options on Net::HTTP

Run this in an empty directory. Creating the clients does not open a connection.

```sh
cat > options.rb <<'RUBY'
require "net/http"
http = Net::HTTP.new("127.0.0.1", 1, nil)
p [:proxy_address=, :continue_timeout=, :ca_path=, :cert=, :key=].map { |m| http.respond_to?(m) }
begin
  Net::HTTP.new("127.0.0.1", 1, "127.0.0.1", 2)
  puts "configured"
rescue NotImplementedError
  puts "unsupported"
end
RUBY
ruby options.rb
spinel options.rb -o options
./options
```

CRuby prints five true values and `configured`. Spinel prints five false values and
`unsupported`. Until those setters are available, the package uses the native
Net::HTTP connection hook to reach an HTTP proxy. For HTTPS it opens a CONNECT tunnel
and lets Net::HTTP perform TLS with the origin name. The upload hook waits for the
configured continue timeout. The native client rejects TLS options it cannot apply.

## 14. A failed handshake affects the next read on another connection

With the local certificate from example 12, use a loopback HTTPS server that keeps
HTTP/1.1 sessions open and returns 200 to HEAD. Pass its port in `TLS_PORT` and the
path to its self-signed certificate in `TLS_CA`. The second connection uses system
trust and must reject the test certificate. Run once without `RESET` and once with
`RESET=1`.

```sh
cat > sibling.rb <<'RUBY'
require "net/http"
require "openssl"
def connection(port)
  h = Net::HTTP.new("127.0.0.1", port, nil)
  h.use_ssl = true
  h.verify_mode = OpenSSL::SSL::VERIFY_PEER
  h.max_retries = 0
  h
end
port = ENV.fetch("TLS_PORT").to_i
good = connection(port)
store = OpenSSL::X509::Store.new
store.add_cert(OpenSSL::X509::Certificate.new(File.read(ENV.fetch("TLS_CA"))))
good.cert_store = store
good.start
puts good.head("/first").code
begin
  connection(port).start
rescue OpenSSL::SSL::SSLError
  puts "rejected"
  OpenSSL::SSL::SSLContext.new.min_version = nil if ENV["RESET"]
end
begin
  puts good.head("/next").code
rescue OpenSSL::SSL::SSLError => e
  puts e.message
end
good.finish
RUBY
ruby sibling.rb
spinel sibling.rb -o sibling
./sibling
RESET=1 ./sibling
```

The peer received both HEADs on the first connection in every run. CRuby prints
`200`, `rejected`, `200`. Spinel instead ends with `SSL_read` and `shutdown while in init`.
With RESET it agrees with CRuby. In the pinned openssl package a failed
`connect_nonblock` leaves the handle for `sysclose`, which calls `SSL_shutdown`.
The blocking handshake uses `Native.discard` on failure and clears the error queue.
The temporary workaround in `UploadConnection#connect` uses the bounds check on a
throwaway SSLContext to clear that thread's queue. It leaves both live connections'
trust settings alone and raises the original error. Remove it when Spinel discards
the failed handshake cleanly.
