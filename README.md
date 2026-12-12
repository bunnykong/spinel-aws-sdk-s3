# spinel-aws-sdk-s3

Ruby programs can call `Aws::S3::Client` and `Aws::S3::Presigner` on CRuby and in a Spinel native
binary. The package implements the following 16 operations from `aws-sdk-s3` 1.229.0.

| API | Operations |
| --- | --- |
| Objects | `head_object`, `get_object`, `put_object`, `delete_object`, `copy_object` |
| Collections | `delete_objects`, `list_objects_v2`, `list_object_versions` |
| Multipart | `create_multipart_upload`, `upload_part`, `upload_part_copy`, `complete_multipart_upload`, `abort_multipart_upload` |
| Tags and attributes | `put_object_tagging`, `get_object_tagging`, `get_object_attributes` |

Add a local checkout with `spin add aws-sdk-s3 --path ../spinel-aws-sdk-s3`. On CRuby, install
the `rexml` gem and add the checkout to the load path. Both runtimes use the same require.

```ruby
require "aws-sdk-s3"

s3 = Aws::S3::Client.new(region: "us-east-1", endpoint: "http://127.0.0.1:9000", force_path_style: true)
written = s3.put_object(bucket: "willow-archive", key: "notes/tide + sun", body: "high tide")
object = s3.get_object(bucket: "willow-archive", key: "notes/tide + sun", if_match: written.etag)
puts object.body.read
```

## Requests and results

`script/generate` reads the SDK's service model on CRuby. The committed tables describe member
types, nesting, requiredness, names and locations on the wire, pagination tokens and service errors.
The client and presigner share the resulting validation and serialization code. The client validates nested members before sending.

Each client operation accepts a parameter hash, Ruby keywords or the matching
`Aws::S3::Types` request struct. Nested structs must have the type declared for that member.
For example, a typed batch delete needs an `ObjectIdentifier` for each object. A misspelled
non-nil parameter or a wrong struct type raises `ArgumentError` before transmission.
The presigner accepts a parameter hash with operation inputs and presign options.

Upload a binary String or a stream that supports `read`, `rewind` and reports its total byte length with `size`.
File, StringIO and Tempfile replay directly. Other sized streams are spooled for signing and replay.
An automatic checksum reads the whole body from byte zero. Without one, start the stream at byte zero.
An unsized stream raises `ArgumentError` before the package reads it or sends a request.

For GET, omit the target for an in-memory body, pass a block that accepts `(chunk, headers)`,
or pass `response_target:` with a String path, Pathname, Proc, or a writable IO supporting
`write` and `rewind`. This includes File, StringIO, Tempfile and writable descriptors.
An explicit target takes precedence over a block. A caller-owned IO is returned by identity
and rewound when the HTTP attempt ends. A retry into that IO truncates it first and restarts
the entire GET, even when the first attempt received zero bytes. Following a redirect also clears any
intermediate response written to that IO. An IO without `truncate`
raises `Seahorse::Client::NetworkingError` on truncation and retains its existing contents,
including any prefix overwritten by the first attempt. If the retry returns a service error,
a File or StringIO contains the error response bytes and sits at position zero.

## Response interface

- **Results.** A successful call returns `Seahorse::Client::Response`. Every modeled output
  member has a getter and setter shared with `data`, the underlying typed Ruby Struct.
  Collections and metadata retain mutations. `[]` and `[]=` accept member names and integer
  indices. An unknown name raises `NameError` and an out-of-bounds index raises `IndexError`.
  `members`, `values_at` (integer indices or ranges), `key?`, `size`, `count`, `empty?`,
  `to_h` and `to_hash` follow the modeled struct. `size` uses the modeled value when the shape
  has a member named `size`. `count` counts members, ignores its block and raises
  `ArgumentError` for an argument. On Spinel `faa18db1e4`, an indexed assignment on
  the same response can make the compiler turn a block-form `count` into an implicit page
  walk. That call raises `NoMethodError` before yielding or fetching another page.
  `response.members.size` gives the field count in that program. `dup` and `clone` retain
  the modeled readers and writers.
  `response.to_json` produces an object with non-nil fields. Standalone `data.to_json`
  produces a JSON string with the SDK's inspected fields, including nils and redactions. `successful?` is true,
  `error` is nil and `on_success { |response| ... }` yields and returns the response.
  `checksum_validated` gives the verified algorithm name or nil.
- **Pages.** Use `each` or `each_page`, with a block or as an Enumerator. `next_page?`,
  `last_page?` and `next_page(overrides = {})` use the operation's continuation tokens.
  Asking for a page past the end raises `Aws::PageableResponse::LastPageError` with a
  `response` reader. A clone retains the first cached `next_page?` result. Version listings request URL encoding by
  default and decode returned keys. An explicit `encoding_type` preserves the encoded values.
- **Context and headers.** `context` exposes `client`, `operation_name`, `params`,
  `retries` (zero on the first attempt) and `http_response`. A typed request keeps the original
  struct as `params`, including checksum defaults applied by the SDK. The HTTP response exposes
  `status_code`, `headers` and `body`. Both HTTP and block headers accept case-insensitive
  String or Symbol names for `[]`, `[]=`, `key?`, `has_key?`, `include?`, `delete` and
  `values_at`. They support `each`, `each_pair`, `keys`, `values`, `update`, `clear`,
  `to_h` and `to_hash`. Assignment stringifies values, including nil and false. Iteration uses lowercase String keys.
  A saved header enumerator sees edits to its original hash. After `clear`, it still iterates that hash.
- **Bodies.** An untargeted GET returns a rewound StringIO. A supplied IO keeps its own
  interface. A path returns a managed body supporting `read`, `write`, `size`, `open?`,
  `close` and `rewind`. Only an explicitly ranged path exposes `path` and `closed?`. For an
  ordinary GET its `rewind` and `truncate` are no-ops during resume. The file closes on
  success. A path preserves the existing mode. Failure preserves the delivered prefix of
  an ordinary GET and removes an opened explicitly ranged target. A callback body counts
  delivered bytes with `size`, returns the callback value from `write`, and reads as empty. Its ordinary GET
  form also exposes no-op `rewind` and `truncate`. [Streaming example](examples/read_object.rb)
- **Errors.** S3 service errors derive from `Aws::Errors::ServiceError` through
  `Aws::S3::Errors::ServiceError`. They expose `code`, `message`, `context`, `retryable?`
  and `throttling?`. A GET `InvalidObjectState` exposes typed `data`, `storage_class`
  and `access_tier`. On PUT both field readers raise `NameError` on the empty error data. Network and ordinary GET callback exceptions expose `original_error`.
  A callback exception on an explicitly ranged GET propagates directly, with IO errors
  wrapped in `Seahorse::Client::NetworkingError`.

A modeled reader or setter appears in `respond_to?` only on results that provide it.
An unimplemented SDK response method such as `pager` raises `NoMethodError`.
Calling `path` on an ordinary managed body also raises `NoMethodError`.

## Checksums and wire encoding

The default request policy, `when_supported`, sends CRC32 for PUT and UploadPart unless
the caller supplies a checksum. S3 stores that checksum. HEAD and GET with
`checksum_mode: "ENABLED"` can read it back. `when_required` still sends CRC32 on required
XML requests, including bulk delete and tag writes. Explicit automatic upload algorithms
are CRC32, SHA-1 and SHA-256. CRC32C and CRC64NVME uploads accept a precomputed checksum.
Requesting an unavailable automatic upload algorithm raises `ArgumentError` before transmission.

The transport sends checksum headers and signs the payload SHA-256, including on HTTPS.
The SDK can send the checksum in a trailer or sign TLS body bytes as `UNSIGNED-PAYLOAD`.
The checksum algorithm, digest, object bytes and metadata remain the same in either encoding.
A nonempty upload uses `Expect: 100-continue` with a positive continue timeout and Accelerate off.
An immediate precondition failure leaves a File unread. With an automatic checksum,
the same failure leaves a sized adapter rewound. If a peer consumes the body and
closes before returning headers, the cursor records the bytes consumed.

GET requests checksums by default. Set `response_checksum_validation: "when_required"` to
request them only with `checksum_mode: "ENABLED"`. GET selects the first returned checksum
in SDK priority order (CRC32, CRC32C, CRC64NVME, SHA-1, SHA-256). A composite checksum
with a part-count suffix ends validation for the response. A whole-object mismatch raises
`Aws::Errors::ChecksumError`. The digest is incremental. The package validates CRC32C and CRC64NVME
in plain Ruby. It reports the algorithm in `checksum_validated`, as the SDK does with its
optional `aws-crt` extension. The pinned gem without CRT skips these two algorithms.

## Signing and configuration

`Aws::S3::Presigner.new` uses a default client. Pass `client:` to use an existing one.
Both presigner methods accept the modeled inputs for all 16 operations. Specify `whitelist_headers`
to sign conditional headers the SDK excludes by default.

```ruby
presigner = Aws::S3::Presigner.new(client: s3)
url, headers = presigner.presigned_request(:upload_part, bucket: "willow-archive", key: "notes/atlas",
                                         upload_id: upload_id, part_number: 1, expires_in: 300)
```

Send the returned headers and any caller-specified HTTP headers listed in `X-Amz-SignedHeaders`
with the request. Presigning defaults to 900 seconds and accepts up to seven days.
`virtual_host: true` uses the bucket as the host. Regional endpoints honor `secure: false`.
A custom endpoint keeps its configured scheme.

Set the region with `region:`, `AWS_REGION`, `AMAZON_REGION`, `AWS_DEFAULT_REGION` or the selected
profile, in that order. Without a region, construction raises `Aws::Errors::MissingRegionError`.
The default profile is `default`. Select another with `profile:` or `AWS_PROFILE`.
`AWS_DEFAULT_PROFILE` selects a credential profile only when those two are absent.
Client calls and offline presigning use the same resolver.
`AWS_CONFIG_FILE` and `AWS_SHARED_CREDENTIALS_FILE` override `~/.aws/config` and
`~/.aws/credentials`. Config uses `[profile name]` and credentials uses `[name]`.
Each process reads the two files and their default settings profile once. Changing `AWS_PROFILE`
then selects new credentials for clients and presigners. The endpoint, region and other file
settings still come from the initial profile. An explicit `profile:` selects both settings and credentials.
Both use `[default]`. The pinned SDK also accepts bare or `profile`-prefixed section names in either file.
File paths expand a leading `~`. Keys and section names are case-sensitive. A semicolon
preceded by whitespace starts an inline comment. A trailing `#` in a value stays in the value.
Unrecognized lines in an unused profile do not prevent a valid configuration from loading.
When both files set a region, retry option, checksum policy or endpoint flag, the credentials
file wins. With `AWS_SDK_CONFIG_OPT_OUT` set, only the credentials file is read.

An explicit `endpoint:` wins over `AWS_ENDPOINT_URL_S3`, then `AWS_ENDPOINT_URL`, then
the selected profile's `services` section for S3, then that profile's `endpoint_url`.
The SDK reads endpoint URLs from the config file. An explicit `endpoint: nil` bypasses
configured URLs and treats the generated HTTPS endpoint as an override. It keeps HTTPS on
presigning and rejects FIPS, dual-stack or Accelerate combinations. The `aws-global`
region keeps the global host and signs in us-east-1. A missing referenced services
section raises `Aws::Errors::UnsupportedConfigurationError` naming the section.
`use_fips_endpoint:`, `use_dualstack_endpoint:` and `s3_us_east_1_regional_endpoint:` take
precedence over `AWS_USE_FIPS_ENDPOINT`, `AWS_USE_DUALSTACK_ENDPOINT` and
`AWS_S3_US_EAST_1_REGIONAL_ENDPOINT`, then their same-named profile keys.
Use booleans for the first two constructor options and `"legacy"` or `"regional"` for the third.

Supply an `Aws::Credentials` object, a complete `access_key_id:` and `secret_access_key:` pair
with optional `session_token:`, or the corresponding `AWS_ACCESS_KEY_ID`,
`AWS_SECRET_ACCESS_KEY` and `AWS_SESSION_TOKEN` variables. The selected profile also supplies
static keys. The credential chain also recognizes `AMAZON_ACCESS_KEY_ID`, `AWS_ACCESS_KEY`,
`AMAZON_SECRET_ACCESS_KEY`, `AWS_SECRET_KEY` and `AMAZON_SESSION_TOKEN`. The credentials file's complete pair takes precedence over the config file's pair.
Explicit client credentials come first. An explicit `profile:` checks that profile before the
environment keys. With `AWS_PROFILE`, the environment keys take precedence. With metadata
disabled and no selected credentials, signing raises the corresponding missing-credentials error.

DNS-compatible buckets use virtual hosts on regional and custom endpoints. Use `force_path_style: true`
for a loopback fixture. FIPS aliases select the FIPS endpoint and the signing region. HTTPS verifies
the peer and hostname. Set `ssl_ca_bundle:`, `AWS_CA_BUNDLE` or the profile's `ca_bundle` for a private CA. An unusable CA file
raises `Seahorse::Client::NetworkingError` with an `OpenSSL::SSL::SSLError` as its `original_error`. The client follows
a 307 redirect with an absolute HTTP(S) Location by default and preserves its raw query.
A missing or relative Location raises `ArgumentError` before a second request. A nonempty
redirected request body is supported only for a PUT on the same scheme, host and port.
Other body redirects raise `ArgumentError` before forwarding the body. Set `follow_redirects: false` to receive the service error.

`client.config` exposes the configured region, endpoint, credentials, addressing, timeouts and retry
options. The shared profile honors `retry_mode`, `max_attempts`, `correct_clock_skew`,
`request_checksum_calculation` and `response_checksum_validation`. Constructor options
take precedence over their `AWS_` environment variables and then profile settings.
Without retry overrides the pinned SDK uses legacy mode, with three retries after the first
attempt. In standard and adaptive modes `max_attempts` includes the first attempt. The SDK's retry
code tables cover throttling, server, timeout and bad-digest responses.

Clients share idle HTTP sessions by scheme, host, port, proxy, timeouts and TLS settings.
Each request has exclusive use of a session until its body is read. The next checkout
drops stale sessions. The defaults in seconds are 15 for `http_open_timeout:`, 60 for
`http_read_timeout:`, 5 for `http_idle_timeout:` and 1 for `http_continue_timeout:`.
A zero or nil continue timeout omits Expect. A closed idle socket can reconnect before
a write. A failed request discards its connection and uses the SDK retry budget.
Call `Aws.empty_connection_pools!` in a forked child before starting worker threads.

Use `http_proxy:` with an HTTP URI for both HTTP and HTTPS destinations. HTTPS uses
a CONNECT tunnel. Peer verification is on by default. Use `ssl_ca_bundle:` or
`ssl_ca_store:` for private trust roots. On Spinel `faa18db1e4`, Net::HTTP lacks
the setters for a CA directory, client certificate and client key. A verified HTTPS
request with `ssl_ca_directory:`, `ssl_cert:`, `ssl_key:` or a combined store and
bundle raises `Aws::Errors::UnsupportedConfigurationError` there. Spinel accepts
`ssl_timeout:` but does not cache TLS sessions across connections.

Rescue `Aws::Errors::ServiceError` for all modeled service failures or a named class under
`Aws::S3::Errors`. Errors carry the service code, message and HTTP context. A write that returns
HTTP 200 with an S3 error document raises the modeled exception. GET object bytes can contain any XML.

## Deliberate differences

- **Resumed GET.** After delivering a prefix to a block or path, resumption requires the
  first reply's strong ETag and original length. The retry replaces even a wildcard or
  multi-value caller condition with that exact ETag. It accepts only a 206 for the
  remaining range with matching ETag, total and length. A lengthless suffix is checked
  on disk before delivery. A missing or weak validator, changed version, rejected automatic
  precondition or invalid range raises `Seahorse::Client::NetworkingError` and preserves
  the delivered prefix. If the original caller condition already named that exact ETag,
  a 412 retains its service error. Caller-owned IO restarts from zero on an eligible retry.
- **Same-origin PUT redirect.** On a followed 307 the transport rewinds and replays the
  full body with a fresh signature. The pinned gem can advertise the original length,
  send zero bytes and time out.

## Limits

- A provider-specific code outside the generated catalog raises `Aws::S3::Errors::ServiceError` with
  the original code and status. The SDK creates a class for an unfamiliar code at runtime.
- Pass a symbol such as `:get_object` for bucket-qualified presigning. With the string `"get_object"`,
  the pinned SDK signs the service endpoint and object path without the bucket unless `virtual_host: true`.
  This package reproduces both forms. The presigner consumes its options from the supplied hash.
- XML behavior follows the pinned REXML adapter. Flattened collections use `Aws::Xml::DefaultList`,
  whose empty value answers true to `nil?`. A present, wrapped tag set is an ordinary array.
  An omitted tag set is a default list.
- **Upload streams.** With an automatic checksum, a positioned stream sends its full body. Otherwise a
  nonzero position raises `ArgumentError` before sending. A stream that exposes `pos` keeps that offset on refusal.
  For a sized adapter without `pos`, the package checks the spooled byte count against its size before sending.
  A conflicting explicit `content_length` also raises `ArgumentError`. The gem can send an unsized stream
  without a length and receive `Aws::S3::Errors::MissingContentLength` (411). This package requires a
  nonnegative integer byte size and raises `ArgumentError` before reading an unsized stream.
- **Clock skew.** As in the gem, standard and adaptive modes correct a skewed signing time.
  Legacy mode and `AWS_CORRECT_CLOCK_SKEW=false` can retry with the original clock and return
  the service error. `correct_clock_skew:` overrides the environment and profile setting. Only lowercase
  `true` and `false` are valid in the environment and profile. An empty profile assignment uses
  the default. A whitespace-only profile value or another invalid value raises `ArgumentError`.
- **JSON footprint.** Spinel links its JSON implementation even for a program that only calls
  HEAD. On the pinned compiler, moving the require into the serialization methods prevents
  compilation. Autoloading JSON or a small encoder also fails in the native loader. The
  package loads JSON once to keep both response and struct serialization available.
  Rails programs already using JSON share that implementation.
- **Configuration and service scope.** The generator records the shared profile settings
  read by the pinned S3 client plugins. An unimplemented selected option, environment variable or profile setting raises
  `Aws::Errors::UnsupportedConfigurationError` naming its key. The same error identifies
  a selected SSO, login, process, role, source profile, web identity, container or instance
  metadata provider. Credentials with higher precedence can satisfy the chain first.
  Set `AWS_EC2_METADATA_DISABLED=true` to disable the metadata fallback.
  Unsupported parameters, presign operations and endpoint options raise `ArgumentError`. Bucket
  ARNs, directory buckets, multi-region access points and Object Lambda require other endpoint
  rules. TransferManager, the resource API, Active Storage, middleware and other AWS services
  are outside this interface.
- The pinned MinIO rejects a multi-attribute request with the SDK's comma-and-space header. It accepts
  individual attributes. The loopback protocol tests also exercise a successful combined response.

## Verification

Set `RUBY` and `SPINEL` to the CRuby and native compiler executables. `script/test` exercises the client
on both runtimes. `script/oracle` compares the same call sites with the pinned gem, including every
modeled top-level input and result reader, nested XML, retry sequences, disk state and fixed-time signatures.
Both scripts use synthetic data and loopback peers. The oracle also requires Docker, OpenSSL, curl and Python 3. To compare the six CRC32C and CRC64NVME
responses against an additional CRT-enabled gem, set `S3_CRT_RUBYLIB` to its Ruby load path. The regular
three-way reference uses the pinned SDK without CRT.

```sh
gem install --no-document aws-eventstream:1.4.0 aws-partitions:1.1253.0 aws-sigv4:1.12.1 jmespath:1.6.2 \
  aws-sdk-core:3.254.1 aws-sdk-kms:1.130.0 aws-sdk-s3:1.229.0 rexml:3.4.4
export S3_DOCKER_LOCK=/path/to/the/shared-docker.lock
script/generate --check
script/test
script/oracle
```

Run the oracle with CRuby 4.0.7 and a separate gem home. Cache the image digest in `oracle/lab.rb` first.
The runner holds the host lock while creating and removing its own `s3pkg-` resources. The service uses
a tmpfs, a local test CA, fresh credentials and a loopback-only port. It compares versioned writes, reads,
TLS rejection and a 200 MiB streaming GET. Pass an operation name to `script/oracle` to run an individual
MinIO scenario. Set `S3_SIGV4_EXAMPLE_ID` to the published AWS example key ID to include the AWS query
test vector. With the variable unset, the runner reports the query vector as `SKIPPED`. [Signing examples](https://docs.aws.amazon.com/AmazonS3/latest/developerguide/sig-v4-header-based-auth.html)
and [Spinel reductions](SPINEL-GAPS.md).

## License

The package is licensed under Apache-2.0. The S3 shapes and static bindings derive from the AWS SDK for
Ruby. The generator and hand-written client are original code. [License](LICENSE) and [attribution](NOTICE).
