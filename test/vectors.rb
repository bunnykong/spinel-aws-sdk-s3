# frozen_string_literal: true

require "aws-sdk-s3"

# The public AWS S3 examples use this illustrative key pair for both kinds of signature.
example_id = ENV["S3_SIGV4_EXAMPLE_ID"]
creds = Aws::Credentials.new(example_id || "fixture-id", "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY")
signer = Aws::S3::Signer.new("us-east-1", creds)
clock = Time.utc(2013, 5, 24)
host = "examplebucket.s3.amazonaws.com"
empty = OpenSSL::Digest::SHA256.hexdigest("")
gets = signer.authorize("GET", "/test.txt", [], {"host" => host, "range" => "bytes=0-9"}, empty, clock)
raise "GET vector" unless gets.signature == "f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41"
life = signer.authorize("GET", "/", [["lifecycle", ""]], {"host" => host}, empty, clock)
raise "subresource vector" unless life.signature == "fea454ca298b7da1c68078a5d1bdbfbbe0d65c699e0f91ac7a200a0136783543"
headers = {"host" => host, "date" => "Fri, 24 May 2013 00:00:00 GMT", "x-amz-storage-class" => "REDUCED_REDUNDANCY"}
put = signer.authorize("PUT", "/test%24file.text", [], headers, OpenSSL::Digest::SHA256.hexdigest("Welcome to Amazon S3."), clock)
raise "PUT vector" unless put.signature == "98ad721746da40c64f1a55b78f14c238d841ea1380cd77a1b5971af0ece108bd"
listing = signer.authorize("GET", "/", [["prefix", "J"], ["max-keys", "2"]], {"host" => host}, empty, clock)
raise "listing vector" unless listing.signature == "34b48302e7b5fa45bde8084f4b7868a86f0a534bc59db6670ed5711ef69dc6f7"
if example_id
  url = signer.presign("GET", "/test.txt", [], {"host" => host}, 86400, clock)
  raise "query vector" unless url.end_with?("aeeed9bbccd4d02ee5c0109b86d86835f995330da4c265957d157751f604d404")
  puts "5 AWS SigV4 vectors passed"
else
  puts "4 AWS header vectors passed"
  puts "Published SigV4 query vector SKIPPED (S3_SIGV4_EXAMPLE_ID unset)"
end

# Known residues from AWS Common Runtime's aws-checksums, split across updates.
bytes = (0..255).to_a.pack("C*") * 9
{"CRC32C" => "Kd7ynA==", "CRC64NVME" => "Kmr8T2Z6Cn0="}.each do |algorithm, expected|
  sum = Aws::S3::Checksum.new(algorithm)
  sum.update(bytes.byteslice(0, 101))
  sum.update(bytes.byteslice(101..))
  raise "#{algorithm} streaming vector" unless sum.encoded == expected
end
puts "2 incremental CRC vectors passed"
