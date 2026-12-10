# frozen_string_literal: true

module ProfileContracts
  class StoragePeer < ConformancePeer
    def reset_counts = @counts.clear

    def response(label, count, method, route, headers)
      case label
      when "one-attempt" then count == 1 ? failure("SlowDown", 503) : [200, {}, "retried"]
      when "when-required"
        checksum = headers["x-amz-checksum-mode"] ? {"x-amz-checksum-sha256" => "incorrect"} : {}
        [200, checksum, "fixture"]
      when "automatic" then [200, {"ETag" => '"written"'}, ""]
      when "trust" then [200, {}, "body\0end"]
      else super
      end
    end
  end

  def self.selected_provider(key, name)
    {refusal: key, sdk: ["SelectedCredentialProvider", "Aws::" + name]}
  end

  def self.setting_cases(dir, ruby)
    root = DEFAULT + KEYS
    local = "http://127.0.0.1:9230/local"
    file = root + "endpoint_url=#{local}\n"
    policy = "retry_mode=standard\nmax_attempts=1\nrequest_checksum_calculation=when_supported\n" \
             "response_checksum_validation=when_required\ncorrect_clock_skew=false\n"
    policy_keys = %w[AWS_REQUEST_CHECKSUM_CALCULATION AWS_RESPONSE_CHECKSUM_VALIDATION].to_h { |key| [key, nil] }
    local_answer = answer("us-east-1", "127.0.0.1", "127.0.0.1", "/local/orchard/note")
    program = File.join(dir, "provider.rb")
    File.write(program, 'require "json"; puts JSON.generate({"Version"=>1,"AccessKeyId"=>"proc","SecretAccessKey"=>"fixture"})')
    process_setting = "credential_process=#{ruby} #{program}\n"
    provider = lambda { |reason, sdk| {refusal: reason, sdk: sdk} }
    policy_answer = ["standard", 1, "when_supported", "when_required", false]
    apple = "[profile apple]\nregion=eu-west-1\nendpoint_url=http://127.0.0.1:9230/first\ncorrect_clock_skew=true\n"
    pear = "[profile pear]\nregion=eu-west-2\nendpoint_url=http://127.0.0.1:9230/second\ncorrect_clock_skew=false\n"
    keys = "[apple]\n" + KEYS.sub("=profile", "=apple") + "[pear]\n" + KEYS.sub("=profile", "=pear")
    switched = ["/first/orchard/note", "pear", "eu-west-1"]
    [
      ["default profile alias", file + NAMED, "[orchard]\n" + KEYS.sub("=profile", "=orchard-file"),
       {"AWS_DEFAULT_PROFILE"=>"orchard"}, local_answer.dup.tap { |row| row[4] = "orchard-file" }],
      ["legacy credential names", file, "", {"AMAZON_ACCESS_KEY_ID"=>"alias","AMAZON_SECRET_ACCESS_KEY"=>"value","AMAZON_SESSION_TOKEN"=>"leaf"},
       local_answer.dup.tap { |row| row[4] = "alias" }],
      ["alternate credential names", file, "", {"AWS_ACCESS_KEY"=>"short","AWS_SECRET_KEY"=>"value","AMAZON_SESSION_TOKEN"=>"leaf"},
       local_answer.dup.tap { |row| row[4] = "short" }],
      ["tilde config", file, "", {"AWS_CONFIG_FILE"=>"~/config"}, local_answer],
      ["standalone presigner services", DEFAULT+"services=tree\n[services tree]\ns3 =\n  endpoint_url=#{local}\n",
       "[blue]\n"+KEYS.sub("=profile","=blue-file"), {"AWS_CONFIG_FILE"=>"~/config", "AWS_DEFAULT_PROFILE"=>"blue"},
       ["127.0.0.1", 9230, "/local/orchard/note", "blue-file", "us-east-1", "leaf"]],
      ["standalone presigner selected provider", file+"source_profile=absent\n", "", {},
       provider.call("source_profile", ["Aws::Errors::NoSuchProfileError"])],
      ["tilde credential file", file, "[default]\n"+KEYS.sub("=profile","=file"), {"AWS_SHARED_CREDENTIALS_FILE"=>"~/credentials"},
       local_answer.dup.tap { |row| row[4] = "file" }],
      ["offline CA bundle", file+"ca_bundle=#{dir}/missing-ca.pem\n", "", {}, local_answer],
      ["empty provider keys", file+"source_profile=\ncredential_process=\n", "", {}, local_answer],
      ["credential comment", file, "[default]\n"+KEYS.sub("=profile","=profile ; trailing"), {}, local_answer],
      ["endpoint comment", file.sub(local, local+" ; comment"), "", {}, local_answer],
      ["uppercase endpoint flag", file+"ignore_configured_endpoint_urls=TRUE\n", "", {}, answer],
      ["bad unused section", file+"[profile blue]\nstray line\n", "", {}, local_answer],
      ["explicit with bad section", file+"[profile blue]\nstray line\n", "", {}, answer("us-east-1","127.0.0.1","127.0.0.1","/option/orchard/note","option",nil)],
      ["invalid section header", root+"[profile blue] trailing text\nendpoint_url=#{local}\n", "", {}, local_answer],
      ["tilde services", root+"services=tree\n[services tree]\ns3 =\n  endpoint_url=#{local}\n", "", {"AWS_CONFIG_FILE"=>"~/config"}, local_answer],
      ["profile policies", file+policy, "", policy_keys, policy_answer],
      ["credential policies", file, "[default]\n"+policy, policy_keys, policy_answer],
      ["environment policies", file+policy, "", {"AWS_RETRY_MODE"=>"adaptive","AWS_MAX_ATTEMPTS"=>"4"}, ["adaptive",4,"when_required","when_required",false]],
      ["shared files replaced", file, "[default]\n" + KEYS.sub("=profile", "=apple"), {}, [["/local/orchard/note", "apple", "us-east-1"]] * 3],
      ["environment profile switched", apple + pear, keys, {"AWS_PROFILE"=>"apple"},
       [["/first/orchard/note", "apple", "eu-west-1"], switched, switched, ["/second/orchard/note", "pear", "eu-west-2"], true, false]],
      ["whitespace profile skew", file+"correct_clock_skew=   \n", "", {}, ["ArgumentError"]],
      ["empty profile skew", file+"correct_clock_skew=\n", "", {}, local_answer],
      ["invalid profile skew", file+"correct_clock_skew=TRUE\n", "", {}, ["ArgumentError"]],
      ["invalid environment skew", file, "", {"AWS_CORRECT_CLOCK_SKEW"=>"other"}, ["ArgumentError"]],
      ["environment skew wins", file+"correct_clock_skew=other\n", "", {"AWS_CORRECT_CLOCK_SKEW"=>"true"}, local_answer],
      ["invalid attempts", file+"max_attempts=0\n", "", {}, ["ArgumentError"]],
      ["nil endpoint", file, "", {}, answer("us-east-1","s3.us-east-1.amazonaws.com")],
      ["higher environment setting", file+"defaults_mode=legacy\n", "", {"AWS_DEFAULTS_MODE"=>"standard"}, "AWS_DEFAULTS_MODE"],
      ["higher constructor setting", file+"defaults_mode=legacy\n", "", {"AWS_DEFAULTS_MODE"=>"standard"}, "defaults_mode"],
      ["default process", DEFAULT+process_setting, "", {}, provider.call("credential_process",answer("us-east-1","s3.amazonaws.com","s3.amazonaws.com","/orchard/note","proc",nil))],
      ["alias process", file+"[profile blue]\n"+process_setting, "", {"AWS_DEFAULT_PROFILE"=>"blue"},
       provider.call("credential_process",local_answer.dup.tap { |row| row[4],row[5] = "proc",nil })],
      ["missing source", file+"source_profile=absent\n", "", {}, provider.call("source_profile", ["Aws::Errors::NoSuchProfileError"])],
      ["invalid credential source", file+"credential_source=Orchard\n", "", {}, provider.call("credential_source", ["Aws::Errors::InvalidCredentialSourceError"])],
      ["configured web identity", DEFAULT+"role_arn=orchard\nweb_identity_token_file=#{dir}/token\n", "", {},
       selected_provider("role_arn", "AssumeRoleWebIdentityCredentials")],
      ["configured role", DEFAULT+"role_arn=orchard\nsource_profile=seed\n[profile seed]\n"+KEYS, "", {},
       selected_provider("role_arn", "AssumeRoleCredentials")],
      ["configured SSO", DEFAULT+"sso_account_id=000000000000\nsso_role_name=Orchard\nsso_start_url=http://127.0.0.1:1/local\nsso_region=us-east-1\n", "", {},
       selected_provider("sso_account_id", "SSOCredentials")],
      ["container URI", DEFAULT, "", {"AWS_CONTAINER_CREDENTIALS_FULL_URI"=>"http://127.0.0.1:1/local"},
       selected_provider("container credentials", "ECSCredentials")],
      ["opted out role", file, "[default]\nrole_arn=unused\n"+KEYS, {"AWS_SDK_CONFIG_OPT_OUT"=>"1","AWS_REGION"=>"us-east-1"}, answer]
    ]
  end

  def self.check_transfers(dir, commands, env, config)
    peer = StoragePeer.new(tls_dir: dir)
    policy = "retry_mode=standard\nmax_attempts=1\nrequest_checksum_calculation=when_supported\nresponse_checksum_validation=when_required\n"
    begin
      tls_error = ["Seahorse::Client::NetworkingError", "OpenSSL::SSL::SSLError"]
      cases = {"one-attempt"=>["Aws::S3::Errors::SlowDown"], "when-required"=>"fixture", "automatic"=>'"written"',
               "trust"=>"body\0end", "empty-ca"=>tls_error, "invalid-ca"=>tls_error, "missing-ca"=>tls_error, "idle-timeout"=>8}
      ca_files = %w[empty-ca invalid-ca missing-ca].to_h { |name| [name, File.join(dir, name + ".pem")] }
      File.write(ca_files.fetch("empty-ca"), "")
      File.binwrite(ca_files.fetch("invalid-ca"), "-----BEGIN CERTIFICATE-----\n\xff\n-----END CERTIFICATE-----\n".b)
      commands.each do |runtime, cmd|
        cases.each do |label, answer|
          # Each client gets the first-attempt SlowDown response.
          peer.reset_counts
          url = peer.endpoint + "/" + label
          File.write(config, DEFAULT + KEYS + policy + "endpoint_url=#{url}\nca_bundle=#{ca_files.fetch(label, peer.ca_file)}\n")
          before = peer.requests.size
          vars = env.merge("S3_PROFILE_ENDPOINT"=>url, "AWS_REQUEST_CHECKSUM_CALCULATION"=>nil, "AWS_RESPONSE_CHECKSUM_VALIDATION"=>nil)
          out, err, ok = Open3.capture3(vars, *cmd, label)
          raise "#{label}: #{err.lines.first}" unless ok.success?
          refused = label == "idle-timeout" && runtime != "gem"
          result = JSON.parse(out)
          matches = if refused
                      result.first == "Aws::Errors::UnsupportedConfigurationError" && result.last.include?("http_idle_timeout")
                    else
                      result == answer
                    end
          calls = peer.requests.drop(before)
          expected_calls = refused || ca_files.key?(label) ? 0 : 1
          raise "#{label}/#{runtime}: response or attempt count" unless matches && calls.size == expected_calls
          next if calls.empty?
          headers = calls.first.fetch("headers")
          if label == "automatic"
            raise "stored CRC32" unless headers["x-amz-sdk-checksum-algorithm"] == "CRC32" && headers["x-amz-checksum-crc32"] == "BeVA7g=="
          else
            raise "unexpected download checksum request" if headers.key?("x-amz-checksum-mode")
          end
        end
      end
    ensure
      peer.close
    end
  end
end
