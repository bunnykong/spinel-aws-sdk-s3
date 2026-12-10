# Spinel compatibility

These reductions ran on Spinel `faa18db1e4` and CRuby 4.0.7. Each block is a standalone Ruby program.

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

CRuby prints `3`. The native binary exits with `NoMethodError` for `IO.copy_stream`. The upload signer uses bounded `pread` calls to hash successive byte ranges without moving the file cursor.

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
`CURSOR_ENDPOINT` supplies the loopback peer's port. The transport temporarily seeks the caller's regular
file to the transmitted length after receiving response headers. Retries rewind before sending.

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
The client can correct the cursor once headers arrive. A failed request gives it no reliable
count of the bytes that reached the peer.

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
