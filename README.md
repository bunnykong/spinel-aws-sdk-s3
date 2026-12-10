# aws-sdk-s3 (spinel-aws-sdk-s3)

A Spinel package for Ruby programs that use `Aws::S3::Client` and `Aws::S3::Presigner`.
It implements the object operations below in plain Ruby, signs them with AWS Signature Version 4,
and compiles to a native executable. Version 0.1.0 targets the client API of `aws-sdk-s3` 1.229.0.

Add this checkout to a Spinel project with `spin add aws-sdk-s3 --path ../spinel-aws-sdk-s3`.
The require string is the same on Spinel and CRuby.

```ruby
require "aws-sdk-s3"

s3 = Aws::S3::Client.new(region: "us-east-1", endpoint: "http://127.0.0.1:9000", force_path_style: true)
written = s3.put_object(bucket: "willow-archive", key: "notes/tide + sun", body: "high tide")
object = s3.get_object(bucket: "willow-archive", key: "notes/tide + sun", if_match: written.etag)
puts object.body.read
```

The example uses an existing local bucket and reads static credentials from the environment.
The constructor also accepts an `Aws::Credentials` object or `access_key_id`, `secret_access_key` and
`session_token` keywords. DNS-compatible buckets use virtual-host addressing. A custom `endpoint` or
`force_path_style: true` puts the bucket in the path. HTTPS verifies the certificate and hostname.
Use `ssl_ca_bundle` or `AWS_CA_BUNDLE` to trust a private CA.

## Operations

Request parameters and result readers follow the S3 REST operations. [Amazon S3 API reference](https://docs.aws.amazon.com/AmazonS3/latest/API/API_Operations_Amazon_Simple_Storage_Service.html).

| Calls | Supported behavior |
| --- | --- |
| `head_object`, `get_object` | Version, range on GET, part number and checksum mode on HEAD, ETag conditions, metadata |
| `put_object`, `copy_object` | String or IO upload, versioned copy source, conditional writes, encryption and checksum headers |
| `delete_object`, `delete_objects` | Delete one version or a batch, including quiet mode and per-object errors |
| `list_objects_v2`, `list_object_versions` | Prefix, page size, continuation token, version and delete-marker pagination |
| `create_multipart_upload`, `upload_part`, `upload_part_copy` | Create an upload, send parts or copy a source byte range |
| `complete_multipart_upload`, `abort_multipart_upload` | Complete ordered parts with checksums or abort by upload ID |
| `put_object_tagging`, `get_object_tagging` | Write and read tag sets on a version |
| `get_object_attributes` | ETag, checksum, storage class, object size and multipart details |
| `presigned_url`, `presigned_request` | GET, PUT and upload part, including GET response overrides and signed part headers |

Start seekable upload bodies at byte zero. A positioned file or StringIO would supply fewer bytes than the SDK's
declared length. The package raises `Seahorse::Client::NetworkingError` before sending that upload.

`get_object` returns a readable body, writes to a path passed as `response_target:`, or yields chunks
to a block. A file target is replaced after the transfer completes. A chunk already handed to a block
is delivered once. The streaming example hashes the body as it arrives. [Read an object](examples/read_object.rb).

```ruby
signer = Aws::S3::Presigner.new(client: s3)
url, headers = signer.presigned_request(:upload_part, bucket: "willow-archive",
                                        key: "notes/atlas", upload_id: upload_id,
                                        part_number: 1, checksum_algorithm: "SHA256", expires_in: 300)
```

Send the returned headers with the PUT. For a presigned PUT that specifies `content_type`,
send that Content-Type as well. URL validity defaults to 900 seconds and can extend to seven days.

Service exceptions carry the S3 code and message. Bodyless HEAD errors use their HTTP status.
Copy, part copy and multipart completion also inspect successful HTTP responses for embedded errors.
`max_attempts` includes the initial request. Retryable server responses, throttling and connection failures
use exponential backoff with jitter. `http_open_timeout` and `http_read_timeout` bound socket operations.
Redirects surface as errors.

## Checksums and limits

- The AWS gem computes CRC32 on uploads by default. This package computes an upload checksum when an algorithm
  is requested. It can calculate SHA-256, SHA-1 and CRC32, and forwards caller-supplied checksum headers.
  Batch deletion and tagging send Content-MD5. SigV4 payload hashing is independent of these object checksums.
- Credentials come from static arguments or `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` and
  `AWS_SESSION_TOKEN`. Profiles, instance roles and other discovery providers are outside this release.
- `TransferManager`, the resource API (`Aws::S3::Resource`, `bucket.object`), Active Storage's S3 service,
  SDK plugins and handlers, and other AWS services are outside the package.
- This release models the calls and readers above. It supplies one bounded retry policy for the accepted
  `retry_mode` values. SDK-wide configuration, adaptive rate limiting and general-purpose Seahorse middleware
  are outside this release.
- The pinned MinIO accepts each object attribute individually. It returns `InvalidArgument` for the
  comma-and-space list the AWS gem sends when several attributes are requested together.

## Testing

`script/test` runs the unit programs on CRuby and Spinel and exercises retries, interrupted downloads,
embedded errors and redirects against a loopback HTTP peer. Put the native compiler on PATH or set `SPINEL`.
Set `RUBY` to the desired CRuby executable. To include the full published query example, set
`S3_SIGV4_EXAMPLE_ID` to the public example access-key ID from the AWS documentation.
[AWS header examples](https://docs.aws.amazon.com/AmazonS3/latest/developerguide/sig-v4-header-based-auth.html).
[AWS query example](https://docs.aws.amazon.com/AmazonS3/latest/developerguide/sigv4-query-string-auth.html).

`script/oracle` requires CRuby 4.0.7, Spinel, Docker, OpenSSL, curl and Python 3 for child-process peak RSS.
Install the oracle gems into a separate gem home. The CRuby client requires the `rexml` gem. The isolated reference installation uses `rexml` 3.4.4.

```sh
gem install --no-document aws-eventstream:1.4.0 aws-partitions:1.1253.0 aws-sigv4:1.12.1 jmespath:1.6.2 \
  aws-sdk-core:3.254.1 aws-sdk-kms:1.130.0 aws-sdk-s3:1.229.0 rexml:3.4.4
export S3_DOCKER_LOCK=/path/to/the/shared-docker.lock
script/oracle
```

Make the MinIO image with the digest in `oracle/lab.rb` available to Docker first. The runner holds the host lock
through setup and cleanup. It creates a loopback-only HTTPS service with tmpfs storage, a temporary CA and fresh
credentials. Each scenario runs against that service with the real gem, the package on CRuby and the native package.
Both optional SDK checksum policies are set to `when_required`.

The reference run used Spinel `faa18db1e4`. The signing comparison checks canonical requests, strings to sign and signatures at a fixed time. Its reference
uses the pinned gem's request serialization and SigV4 signer. The wire scenarios compare statuses, typed errors,
readers and binary digests. They also check version pagination, presigned requests, TLS rejection and a 200 MiB streamed
GET. Pass operation names to `script/oracle` to select individual wire scenarios. [Spinel reductions](SPINEL-GAPS.md).

## License

The package is licensed under Apache-2.0. The S3 shapes and static bindings derive from the AWS SDK
for Ruby. The generator and hand-written client are original code. [License](LICENSE) and [attribution](NOTICE).
