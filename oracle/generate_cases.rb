# Generate ordinary Ruby call sites from the pinned gem's public S3 service model.
# Run with the isolated oracle gem home. --check verifies the committed fixtures.
require_relative "versions"
require "json"
require "cgi/escape"
require "time"
require "base64"
require "digest"

DEST = File.expand_path("../test/conformance", __dir__)
OPS = %i[head_object get_object put_object delete_object delete_objects copy_object list_objects_v2 list_object_versions
         create_multipart_upload upload_part upload_part_copy complete_multipart_upload abort_multipart_upload
         put_object_tagging get_object_tagging get_object_attributes].freeze
STAMP = Time.utc(2025, 3, 4, 5, 6, 7)
BYTES = "payload"
API = Aws::S3::Client.api
raise "wrong gem" unless Aws::S3::GEM_VERSION == "1.229.0"

def kind(shape)
  shape.class.name.split("::").last.delete_suffix("Shape")
end

def scalar(name, shape)
  type = kind(shape)
  return STAMP if type == "Timestamp"
  return (name == :is_truncated ? false : true) if type == "Boolean"
  return (name == :part_number ? 1 : 7) if %w[Integer Long].include?(type)
  return BYTES if type == "Blob"
  case name
  when :bucket then "bucket"
  when :key then "object"
  when :copy_source then "bucket/source%20key?versionId=v%2B1"
  when :version_id, :copy_source_version_id then "null"
  when :etag, :if_match, :copy_source_if_match then '"sample"'
  when :if_none_match, :copy_source_if_none_match then "*"
  when :range, :copy_source_range then "bytes=0-2"
  when :acl then "private"
  when :tagging then "color=blue"
  when :storage_class then "STANDARD"
  when :checksum_algorithm then "SHA256"
  when :checksum_type then "COMPOSITE"
  when :checksum_mode then "ENABLED"
  when :server_side_encryption, :sse_customer_algorithm, :copy_source_sse_customer_algorithm then "AES256"
  when :sse_customer_key, :copy_source_sse_customer_key then "f" * 32
  when :content_md5 then Base64.strict_encode64(Digest::MD5.digest(BYTES))
  when :request_payer, :request_charged then "requester"
  when :encoding_type then "url"
  when :object_attributes then "ObjectSize"
  when :content_type then "application/octet-stream"
  when :content_encoding then "identity"
  when :metadata_directive, :tagging_directive then "REPLACE"
  when :expected_bucket_owner, :expected_source_bucket_owner then "000000000000"
  when :checksum_sha256 then Base64.strict_encode64(Digest::SHA256.digest(BYTES))
  else
    return "AQID" if name.to_s.start_with?("checksum_")
    "sample"
  end
end

def sample(name, shape)
  case kind(shape)
  when "Structure"
    return {tag_set: [{key: "color", value: "blue"}]} if name == :tagging
    return {objects: [{key: "object"}], quiet: false} if name == :delete
    return {parts: [{part_number: 1, etag: '"sample"'}]} if name == :multipart_upload
    shape.members.to_h { |k, ref| [k, sample(k, ref.shape)] }
  when "Map" then {"tone" => "blue"}
  when "List" then [sample(name, shape.member.shape)]
  else scalar(name, shape)
  end
end

def literal(value)
  case value
  when Time then "Time.utc(2025, 3, 4, 5, 6, 7)"
  when Hash then "{" + value.map { |k,v| "#{k.inspect} => #{literal(v)}" }.join(", ") + "}"
  when Array then "[" + value.map { |v| literal(v) }.join(", ") + "]"
  else value.inspect
  end
end

def tag(k, contents)
  "<#{k}>#{contents}</#{k}>"
end

# Use different values for adjacent readers so swapped bindings do not pass.
def response_value(name, shape)
  case kind(shape)
  when "Timestamp"
    STAMP + Rational(123456789, 1_000_000_000)
  when "Integer", "Long"
    {content_length: BYTES.bytesize, key_count: 1, max_keys: 13, size: 37, object_size: 407,
     part_number_marker: 2, next_part_number_marker: 4, part_number: 3, total_parts_count: 9,
     max_parts: 5, parts_count: 11, missing_meta: 6, tag_count: 8}.fetch(name, 17)
  when "String"
    case name
    when :version_id then "null"
    when :etag then '"sample"'
    when :content_type then "application/octet-stream"
    when :content_encoding then "identity"
    when :encoding_type then "url"
    when :checksum_algorithm then "SHA256"
    when :checksum_type then "COMPOSITE"
    when :storage_class then "STANDARD_IA"
    else
      name.to_s.start_with?("checksum_") ? Base64.strict_encode64(name.to_s) : "value-#{name}"
    end
  else scalar(name, shape)
  end
end

def xml(name, ref, label = nil)
  shape = ref.shape
  label ||= ref.location_name || name.to_s
  case kind(shape)
  when "Structure"
    tag(label, shape.members.map { |k, child| xml(k, child) }.join)
  when "List"
    inner = shape.member
    item = xml(name, inner, inner.location_name || label)
    inner.location_name ? tag(label, item) : item
  else
    value = response_value(name, shape)
    value = value.utc.iso8601(9) if value.is_a?(Time)
    tag(label, CGI.escapeHTML(value.to_s))
  end
end

def fixture(op, shape)
  body = +""
  headers = {"Content-Type" => "application/xml"}
  payload = shape[:payload]
  shape.members.each do |name, ref|
    case ref.location
    when "header"
      header = ref.location_name
      value = response_value(name, ref.shape)
      value = STAMP.httpdate if value.is_a?(Time) || header.downcase == "expires"
      headers[header] = value.to_s
    when "headers"
      headers["X-Amz-Meta-MiXeD"] = "blue"
    else
      body << (name == payload && kind(ref.shape) == "Blob" ? BYTES : xml(name, ref))
    end
  end
  body = tag(shape.name, body) unless payload || body.empty?
  # HEAD describes stored bytes but sends none. GET's payload is seven bytes.
  [200, headers, body]
end

def reader(lines, path, expression, shape)
  label = path.inspect
  case kind(shape)
  when "List"
    lines << "observe(#{label}) { v = #{expression}; [v.class.name, v.size] }"
    reader(lines, path + "[0]", expression + ".first", shape.member.shape)
  when "Structure"
    lines << "observe(#{label}) { #{expression}.class.name }"
    shape.members.each { |n, r| reader(lines, "#{path}.#{n}", "#{expression}.#{n}", r.shape) }
  when "Blob"
    lines << "observe(#{label}) { v = #{expression}; [v.class.name, v.read] }"
  else
    lines << "observe(#{label}) { typed(#{expression}) }"
  end
end

def setter_example(lines, operation, call, members)
  lines << "\ndef check_#{operation}"
  lines << "  result = #{call}"
  members.each do |key|
    lines << "  previous_#{key} = result.#{key}"
    lines << "  result.#{key} = nil"
    lines << "  raise '#{key} assignment' unless result.data[:#{key}].nil?"
    lines << "  result.data.#{key} = previous_#{key}"
    lines << "  raise '#{key} data assignment' unless result.#{key} == previous_#{key}"
  end
  lines << "  [#{members.size}, result.respond_to?(:size)]\nend"
  lines << "observe(#{operation.to_s.inspect}) { check_#{operation} }"
end

def generate
  common = 'require_relative "common"'
  setter_groups = Array.new(4) { [common] }
  readers = [common, <<~CODE]
    def typed(v)
      case v
      when Time then [v.class.name, v.utc.iso8601(9)]
      when Hash then [v.class.name, v.sort]
      else [v.class.name, v]
      end
    end
  CODE
  inputs = [common]
  sparse = [common, <<~'CODE']
    def sparse_values(response)
      response.data.members.map do |name|
        value = response[name]
        summary = case value
                  when Struct then value.to_h
                  when StringIO then value.read
                  else value
                  end
        [name, value.class.name, value.nil?, summary]
      end
    end
  CODE
  service_types = File.join(Gem.loaded_specs.fetch("aws-sdk-s3").full_gem_path, "lib/aws-sdk-s3/types.rb")
  catalog = File.read(service_types).split(/^    #   \* \* \*Code:\* /).drop(1).map do |section|
    name = section.lines.first.strip
    status = section[/\*HTTP Status Code:\* (\d{3})/, 1]
    # The gem text gives a region-dependent answer for BucketAlreadyOwnedByYou.
    # The two SOAP-only records have no HTTP status. Use 400 to test XML dispatch.
    [name, status ? status.to_i : name == "BucketAlreadyOwnedByYou" ? 409 : 400]
  end
  raise "unexpected catalog" unless catalog.size == 88 && catalog.all? { |k,_| k.match?(/\A\w+\z/) }
  codes = [common, "cases = [", *catalog.uniq.map { |entry| "  #{entry.inspect}," }, "]", <<~'CODE']
    cases.each do |name, status|
      label = "xml-#{name}-#{status}"
      observe(label) do
        peer_client(label, {follow_redirects: false}).get_object(bucket: "bucket", key: "object")
        "success"
      end
    end
  CODE
  presigns = [common, <<~'CODE']
    def signature_fields(url, headers)
      uri = URI.parse(url)
      [uri.scheme, uri.authority, uri.path, URI.decode_www_form(uri.query).sort, headers.sort]
    end

    signer = Aws::S3::Presigner.new(client: Aws::S3::Client.new(options))
    cases = [
  CODE
  fixtures = {}
  OPS.each_with_index do |op, index|
    model = API.operation(op)
    base = {}
    model.input.shape.members.each do |k,r|
      base[k] = sample(k, r.shape) if r.required || %i[body multipart_upload].include?(k)
    end
    sparse << "observe(#{op.to_s.inspect}) { sparse_values(peer_client(#{("sparse-" + op.to_s).inspect}).#{op}(#{literal(base)})) }"
    origin = "peer_client(\"surface-#{op}\")"
    setter_example(setter_groups[index % 4], op, "#{origin}.#{op}(#{literal(base)})", model.output.shape.member_names)
    readers << "\nc = #{origin}\nr = c.#{op}(#{literal(base)})"
    readers << "observe(\"#{op}/response\") { r.class.name }"
    readers << "observe(\"#{op}/data\") { r.data.class.name }"
    readers << "observe(\"#{op}/size\") { [r.respond_to?(:size), r.size, r.members.size] }"
    model.output.shape.members.each { |name, r| reader(readers, "#{op}.#{name}", "r.#{name}", r.shape) }
    inputs << "\nbase = #{literal(base)}"
    model.input.shape.members.each do |name, ref|
      value = literal(sample(name, ref.shape))
      presigns << "  [:#{op}, :#{name}, #{literal(base.merge(name => sample(name, ref.shape)))}],"
      inputs << "c = peer_client(\"input-#{op}--#{name}\")"
      inputs << "observe(\"#{op}.#{name}\") { c.#{op}(base.merge(#{name}: #{value})).context.http_response.status_code }"
    end
    fixtures[op] = fixture(op, model.output.shape)
  end
  presigns << <<~'CODE'
    ]
    cases.each do |op, field, params|
      params[:time] = Time.utc(2025, 3, 4)
      [op, op.to_s].each do |operation|
        label = operation.is_a?(Symbol) ? "#{op}.#{field}" : "string/#{op}.#{field}"
        observe("request/#{label}") do
          url, headers = signer.presigned_request(operation, params.dup)
          signature_fields(url, headers)
        end
        observe("url/#{label}") { signature_fields(signer.presigned_url(operation, params.dup), {}) }
      end
    end
  CODE
  setters = setter_groups.each_with_index.to_h { |lines, i| ["member_setters_#{i + 1}.rb", lines.join("\n") + "\n"] }
  {"sparse.rb" => sparse.join("\n") + "\n", "presign_inputs.rb" => presigns.join("\n") + "\n", "readers.rb" => readers.join("\n") + "\n", "inputs.rb" => inputs.join("\n") + "\n",
   "catalog.rb" => codes.join("\n") + "\n",
   "responses.json" => JSON.pretty_generate(fixtures) + "\n"}.merge(setters).each do |filename, content|
    content = content.rstrip + "\n"
    path = File.join(DEST, filename)
    next if File.exist?(path) && File.binread(path) == content.b
    abort "#{filename} differs from the model" if ARGV == ["--check"]
    File.binwrite(path, content)
  end
end

generate
