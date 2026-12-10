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

Upload bodies accept a binary String, a regular File, StringIO, Tempfile, or an IO-like object
with `read` and `rewind`. Regular files stream from disk. Other streams are spooled from their
current position for signing and replay. The positioned-file and StringIO rules are in Limits.

For GET, omit the target for an in-memory body, pass a block that accepts `(chunk, headers)`,
or pass `response_target:` with a String path, Pathname, Proc, or a writable IO supporting
`write` and `rewind`. This includes File, StringIO, Tempfile and writable descriptors.
An explicit target takes precedence over a block. A caller-owned IO is returned by identity
and rewound on success. A truncated transfer can restart into that IO when it also supports
`truncate(0)`. Otherwise it raises `Seahorse::Client::NetworkingError` with a
`Seahorse::Client::NetHttp::Handler::TruncatedBodyError` cause and preserves the bytes written.

## Response interface

- **Results.** A successful call returns `Seahorse::Client::Response`. Every modeled output
  member has a getter and setter shared with `data`, the underlying typed Ruby Struct.
  Collections and metadata retain mutations. Results support `[]`, `members`, `values_at`
  (integer indices or ranges), `key?`, `count`, `empty?`, `to_h`, `to_hash` and `to_json`.
  JSON contains the non-nil modeled data, including nested objects. `successful?` is true,
  `error` is nil and `on_success { |response| ... }` yields and returns the response.
  `checksum_validated` gives the verified algorithm name or nil.
- **Pages.** Use `each` or `each_page`, with a block or as an Enumerator. `next_page?`,
  `last_page?` and `next_page(overrides = {})` use the operation's continuation tokens.
  Asking for a page past the end raises `Aws::PageableResponse::LastPageError` with a
  `response` reader. Results include Enumerable. Version listings request URL encoding by
  default and decode returned keys. An explicit `encoding_type` preserves the encoded values.
- **Context and headers.** `context` exposes `client`, `operation_name`, `params`,
  `retries` (zero on the first attempt) and `http_response`. The HTTP response exposes
  `status_code`, `headers` and `body`. Both HTTP and block headers accept case-insensitive
  String or Symbol names for `[]`, `[]=`, `key?`, `has_key?`, `include?`, `delete` and
  `values_at`. They support `each`, `each_pair`, `keys`, `values`, `update`, `clear`,
  `to_h` and `to_hash`. Iteration uses lowercase String keys.
- **Bodies.** An untargeted GET returns a rewound StringIO. A supplied IO keeps its own
  interface. A path returns a managed body supporting `path`, `read`, `write`, `size`,
  `open?`, `close` and `rewind`. For an explicit range it also has `closed?`. For an
  ordinary GET its `rewind` and `truncate` are no-ops during resume. The file closes on
  success. A path preserves the existing mode. Failure preserves the delivered prefix of
  an ordinary GET and removes an opened explicitly ranged target. A callback body counts
  delivered bytes with `size`, exposes `write`, and reads as empty. Its ordinary GET
  form also exposes no-op `rewind` and `truncate`. [Streaming example](examples/read_object.rb)
- **Errors.** S3 service errors derive from `Aws::Errors::ServiceError` through
  `Aws::S3::Errors::ServiceError`. They expose `code`, `message`, `context`, `retryable?`
  and `throttling?`. `InvalidObjectState` also exposes its typed `data`, `storage_class`
  and `access_tier`. Network and ordinary GET callback exceptions expose `original_error`.
  A callback exception on an explicitly ranged GET propagates directly, with IO errors
  wrapped in `Seahorse::Client::NetworkingError`.

Other `Seahorse::Client::Response` methods, including `pager`, are not provided.

GET requests checksums by default. Set `response_checksum_validation: "when_required"` to
request them only with `checksum_mode: "ENABLED"`. GET selects the first returned checksum
in SDK priority order (CRC32, CRC32C, CRC64NVME, SHA-1, SHA-256). A composite checksum
with a part-count suffix ends validation for the response. A whole-object mismatch raises
`Aws::Errors::ChecksumError`. The digest is incremental.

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
`AWS_CONFIG_FILE` and `AWS_SHARED_CREDENTIALS_FILE` override `~/.aws/config` and
`~/.aws/credentials`. Config uses `[profile name]` and credentials uses `[name]`.
Both use `[default]`. The pinned SDK also accepts bare or `profile`-prefixed section names in either file.
When both files set a region or endpoint flag, the credentials file wins.

An explicit `endpoint:` wins over `AWS_ENDPOINT_URL_S3`, then `AWS_ENDPOINT_URL`, then
`endpoint_url` in the selected config profile. The SDK reads endpoint URLs from the config file.
`use_fips_endpoint:`, `use_dualstack_endpoint:` and `s3_us_east_1_regional_endpoint:` take
precedence over `AWS_USE_FIPS_ENDPOINT`, `AWS_USE_DUALSTACK_ENDPOINT` and
`AWS_S3_US_EAST_1_REGIONAL_ENDPOINT`, then their same-named profile keys.
Use booleans for the first two constructor options and `"legacy"` or `"regional"` for the third.

Supply an `Aws::Credentials` object, a complete `access_key_id:` and `secret_access_key:` pair
with optional `session_token:`, or the corresponding `AWS_ACCESS_KEY_ID`,
`AWS_SECRET_ACCESS_KEY` and `AWS_SESSION_TOKEN` variables. The selected profile also supplies
static keys. The credentials file's complete pair takes precedence over the config file's pair.
Explicit client credentials come first. An explicit `profile:` checks that profile before the
environment keys. With `AWS_PROFILE`, the environment keys take precedence. With metadata
disabled and no selected credentials, signing raises the corresponding missing-credentials error.

DNS-compatible buckets use virtual hosts on regional and custom endpoints. Use `force_path_style: true`
for a loopback fixture. FIPS aliases select the FIPS endpoint and the signing region. HTTPS verifies
the peer and hostname. Set `ssl_ca_bundle` or `AWS_CA_BUNDLE` for a private CA. The client follows
a 307 redirect with an absolute HTTP(S) Location by default. A relative Location raises
`ArgumentError` before a second request. Set `follow_redirects: false` to receive the service error.

`client.config` exposes the configured region, endpoint, credentials, addressing, timeouts and retry
options. Without retry overrides the pinned SDK uses legacy mode, with three retries after the first
attempt. In standard and adaptive modes `max_attempts` includes the first attempt. The SDK's retry
code tables cover throttling, server, timeout and bad-digest responses.

Rescue `Aws::Errors::ServiceError` for all modeled service failures or a named class under
`Aws::S3::Errors`. Errors carry the service code, message and HTTP context. A write that returns
HTTP 200 with an S3 error document raises the modeled exception. GET object bytes can contain any XML.

## Limits

- The SDK normally adds CRC32 to uploads. This package calculates an upload checksum only when requested.
  Set `request_checksum_calculation: "when_supported"` to opt in to the SDK default.
  Explicit automatic upload algorithms are CRC32, SHA-1 and SHA-256, matching the pinned gem without its
  optional CRT extension. Other algorithms require a precomputed header or raise a named `ArgumentError`.
  Batch deletes and tag writes use Content-MD5 by default. Payload signing also hashes TLS uploads.
- The package validates CRC32C and CRC64NVME downloads itself. The pinned gem needs the optional
  `aws-crt` extension to detect mismatches for these two algorithms.
- A provider-specific code outside the generated catalog raises `Aws::S3::Errors::ServiceError` with
  the original code and status. The SDK creates a class for an unfamiliar code at runtime.
- Pass a symbol such as `:get_object` for bucket-qualified presigning. With the string `"get_object"`,
  the pinned SDK signs the service endpoint and object path without the bucket unless `virtual_host: true`.
  This package reproduces both forms. The presigner consumes its options from the supplied hash.
- XML behavior follows the pinned REXML adapter. Flattened collections use `Aws::Xml::DefaultList`,
  whose empty value answers true to `nil?`. A present, wrapped tag set is an ordinary array.
  An omitted tag set is a default list.
- **Resumed GET integrity deliberately exceeds the pinned gem.** After a truncated ordinary GET
  to a block or path, the retry sends `Range` and the first response's ETag in `If-Match`.
  A caller's own `if_match:` is retained. Without a validator or an original length the request
  stops. The server must return 206 with the same ETag when initially present, the exact remaining
  range and original total, and that many bytes before completion. A lengthless suffix is checked
  on disk before delivery. A changed representation, rejected automatic precondition or invalid
  range raises `Seahorse::Client::NetworkingError` and preserves the delivered prefix. A rejected
  caller precondition retains its service error. A subsequent successful retry keeps the prefix
  even after an intervening service error.
- **Positioned uploads.** A requested automatic checksum rewinds File, StringIO and Tempfile and
  sends the whole object. Otherwise a nonzero position raises `ArgumentError` before sending and
  leaves the cursor in place. The gem can rewind a positioned StringIO or send a partial File
  while advertising its full size. A conflicting explicit `content_length` raises `ArgumentError`.
- **Upload timing and replay.** The package sends the body immediately and omits
  `Expect: 100-continue`. An immediate 412 can consume the upload where the gem leaves it unread.
  A followed absolute same-host 307 replays the complete signed body. The pinned gem can send
  only the original length header and time out. On a File upload that loses the connection before
  receiving headers, Spinel can leave the cursor at zero even after the peer received every byte.
- **Clock skew.** As in the gem, standard and adaptive modes correct a skewed signing time.
  Legacy mode and `AWS_CORRECT_CLOCK_SKEW=false` can retry with the original clock and return
  the service error. `correct_clock_skew:` overrides the environment and profile setting.
- **Response scope.** Output structs serialize to the same JSON object as the response. The
  pinned gem's standalone struct can serialize as an inspection string. The supported result
  and managed-body methods are listed under Response interface. Ranged path bodies wrap a File.
- **Configuration and service scope.** A selected SSO, process, assume-role, web-identity,
  container or instance-metadata provider, or a selected S3 `services` endpoint, raises
  `Aws::Errors::UnsupportedConfigurationError` naming the setting. A reference to a missing
  services section also raises. The client never invokes these providers. Set
  `AWS_EC2_METADATA_DISABLED=true` to disable the metadata fallback.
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
Both scripts use synthetic data and loopback peers. The oracle also requires Docker, OpenSSL, curl and Python 3.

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
test vector. [Signing examples](https://docs.aws.amazon.com/AmazonS3/latest/developerguide/sig-v4-header-based-auth.html)
and [Spinel reductions](SPINEL-GAPS.md).

## License

The package is licensed under Apache-2.0. The S3 shapes and static bindings derive from the AWS SDK for
Ruby. The generator and hand-written client are original code. [License](LICENSE) and [attribution](NOTICE).
