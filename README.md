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
The client and presigner share the resulting validation and serialization code. An unexpected key
(including a nested batch-delete key) raises `ArgumentError` before sending the request.

Read results through accessors, `response.data`, `response[:name]` or `response.to_h`.
Collections and metadata retain mutations. Use `each_page`, `each`, or `next_page?` and
`next_page` to follow a listing. The version-list call requests URL encoding by default and
decodes the returned keys. Set `encoding_type` explicitly to get the encoded values.

GET can return a rewound `StringIO`, yield `(chunk, headers)`, or stream to `response_target:`.
A target takes precedence over a block. A caller-owned IO is returned and rewound. A path or
`Pathname` is written in place, preserving an existing file's mode. Its managed body closes
on success. With attempts available, a short path or block download resumes at the delivered
offset. Exhausting attempts preserves the partial path for an ordinary GET. With an explicit
range, the managed path is removed on failure. An ordinary GET preserves a callback exception in
`NonRetryableStreamingError#original_error`. With an explicit range the callback error propagates directly,
with IO errors wrapped in `Seahorse::Client::NetworkingError`. [Streaming example](examples/read_object.rb).

GET requests checksums by default. Set `response_checksum_validation: "when_required"` to request them
only with `checksum_mode: "ENABLED"`. GET checks the first applicable whole-object checksum in SDK
priority order (CRC32, CRC32C, CRC64NVME, SHA-1, SHA-256). The digest is incremental. A mismatch
raises `Aws::Errors::ChecksumError`. Multipart composite checksums with a part-count suffix describe
a different digest and are skipped, as in the SDK.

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

Set `region:`, `AWS_REGION` or `AWS_DEFAULT_REGION`, in that order. Without a region, client
construction raises `Aws::Errors::MissingRegionError`. Supply an `Aws::Credentials` object, a complete
static keyword pair, or `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` with an optional
`AWS_SESSION_TOKEN`. Missing signing credentials raise at request or presign time.

DNS-compatible buckets use virtual hosts on regional and custom endpoints. Use `force_path_style: true`
for a loopback fixture. FIPS aliases select the FIPS endpoint and the signing region. HTTPS verifies
the peer and hostname. Set `ssl_ca_bundle` or `AWS_CA_BUNDLE` for a private CA. The client follows
a 307 redirect by default. Set `follow_redirects: false` to receive the service error.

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
- A nonzero upload cursor with the SDK's full declared length raises `NetworkingError` before transfer.
  Conflicting explicit `content_length` and body size raise `ArgumentError`. A resumed GET whose server
  ignores the requested byte offset raises `ArgumentError` to prevent duplicate delivery.
- Path-target bodies expose managed-file operations. For an explicitly ranged GET the managed handle
  wraps a File because Spinel cannot subclass File. Opening an IO yourself gives the identical handle back.
- Only the object API above, static credentials and the listed client options are implemented.
  Unsupported parameters, presign operations and endpoint options raise `ArgumentError`. Bucket ARNs,
  directory buckets, multi-region access points and Object Lambda endpoints require other endpoint rules.
  Profiles, instance roles, `TransferManager`, the resource API, Active Storage, SDK middleware and other
  AWS services are outside this package.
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
