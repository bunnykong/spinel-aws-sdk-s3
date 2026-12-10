require_relative "common"

# Compare the selected host, scheme, path and signing region without opening a socket.
regions = %w[us-east-1 us-west-2 cn-north-1 fips-us-east-1]
configs = [{}, {force_path_style: true}, {endpoint: "http://orchard.test:9020/root"},
           {endpoint: "https://orchard.test:9020/root"},
           {endpoint: "http://orchard.test:9020", use_fips_endpoint: true}]
names = ["orchard", "my.bucket", "pear.plum", "UP_R", "123.123.123.123", "a" * 40 + "." + "b" * 40]
flags = [{}, {secure: false}, {virtual_host: true}, {secure: false, virtual_host: true},
         {use_dualstack_endpoint: true}, {use_accelerate_endpoint: true}]
regions.each do |region|
  configs.each_with_index do |cfg, ci|
    client = Aws::S3::Client.new(options.merge(region: region).merge(cfg))
    presigner = Aws::S3::Presigner.new(client: client)
    names.each_with_index do |bucket, bi|
      flags.each_with_index do |option, fi|
        observe("endpoint/#{region}/#{ci}/#{bi}/#{fi}") do
          args = {bucket: bucket, key: "object", time: Time.utc(2025)}.merge(option)
          uri = URI.parse(presigner.presigned_url(:get_object, args))
          [uri.scheme, uri.authority, uri.path, URI.decode_www_form(uri.query).to_h.fetch("X-Amz-Credential")]
        end
      end
    end
  end
end

%w[fips-us-west-2 us-west-2-fips fips-eu-west-1 aws-global].each do |region|
  observe("explicit-nil-endpoint/#{region}") do
    client = Aws::S3::Client.new(options.merge(region: region, endpoint: nil))
    url = Aws::S3::Presigner.new(client: client).presigned_url(:get_object, bucket: "orchard", key: "object", time: Time.utc(2025))
    uri = URI.parse(url)
    [client.config.region, client.config.use_fips_endpoint, uri.host, URI.decode_www_form(uri.query).to_h.fetch("X-Amz-Credential")]
  end
end

%w[aws-global us-east-1 us-west-2].each do |region|
  [{}, {endpoint: nil}].each_with_index do |endpoint, explicit|
    [{}, {s3_us_east_1_regional_endpoint: "regional"}, {use_fips_endpoint: true},
     {use_dualstack_endpoint: true}, {use_accelerate_endpoint: true}].each_with_index do |settings, index|
      client = Aws::S3::Client.new(options.merge(region: region).merge(endpoint).merge(settings))
      observe("endpoint-config/#{region}/#{explicit}/#{index}") { [client.config.region, client.config.endpoint.host] }
      observe("endpoint-option/#{region}/#{explicit}/#{index}") do
        url = Aws::S3::Presigner.new(client: client).presigned_url(:get_object, bucket: "orchard", key: "note", secure: false)
        uri = URI.parse(url)
        [client.config.endpoint.host, uri.scheme, uri.host, uri.path]
      end
    end
  end
end
