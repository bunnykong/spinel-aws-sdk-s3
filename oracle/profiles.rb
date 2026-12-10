# frozen_string_literal: true

require_relative "conformance"
require "fileutils"
require_relative "profile_settings"

module ProfileContracts
  SOURCE = File.join(Conformance::ROOT, "test/contracts/profile.rb")
  DEFAULT = "[default]\nregion=us-east-1\n"
  KEYS = "aws_access_key_id=profile\naws_secret_access_key=invented\naws_session_token=leaf\n"
  ENV_KEYS = {"AWS_ACCESS_KEY_ID" => "environment", "AWS_SECRET_ACCESS_KEY" => "invented", "AWS_SESSION_TOKEN" => "env-session"}
  NAMED = "[profile orchard]\nregion=us-west-1\nendpoint_url=http://127.0.0.1:9201/config\n" + KEYS
  NAMED_KEYS = "[orchard]\nregion=us-east-2\nendpoint_url=http://127.0.0.1:9202/ignored\n" + KEYS.sub("=profile", "=keyfile")
  FLAGS = "use_fips_endpoint=true\nuse_dualstack_endpoint=true\ns3_us_east_1_regional_endpoint=regional\n"

  def self.answer(region = "us-east-1", config_host = "s3.amazonaws.com", host = config_host,
                  path = "/orchard/note", key = "profile", token = "leaf", fips = false, dual = false, east = "legacy")
    [region, config_host, host, path, key, token, fips, dual, east]
  end

  def self.run(oracle)
    ruby = ENV.fetch("RUBY", RbConfig.ruby)
    Dir.mktmpdir("s3pkg-profiles-") do |dir|
      bin = File.join(dir, "client")
      Conformance.compile(SOURCE, bin)
      # Each client gets fresh SDK caches and a synthetic home, including for the
      # test of the SDK's default filenames. No test opens a user's profile.
      FileUtils.mkdir_p(File.join(dir, ".aws"))
      config = File.join(dir, "config")
      credentials = File.join(dir, "credentials")
      base = Conformance.environment.merge("HOME" => dir, "AWS_REGION" => nil, "AWS_ACCESS_KEY_ID" => nil,
                                           "AWS_SECRET_ACCESS_KEY" => nil, "AWS_SESSION_TOKEN" => nil,
                                           "AWS_CONFIG_FILE" => config, "AWS_SHARED_CREDENTIALS_FILE" => credentials)
      named = {"AWS_PROFILE" => "orchard"}
      cfg = DEFAULT + KEYS + NAMED
      keys = "[default]\n" + KEYS + NAMED_KEYS
      service = DEFAULT + KEYS + "endpoint_url=http://127.0.0.1:9200/global\nservices=local\n" +
                "[services local]\ns3 =\n  endpoint_url=http://127.0.0.1:9201/from-services\n"
      flags = answer("us-east-1", "s3-fips.us-east-1.amazonaws.com", "s3-fips.dualstack.us-east-1.amazonaws.com",
                     "/orchard/note", "profile", "leaf", true, true, "regional")
      env_urls = {"AWS_ENDPOINT_URL_S3" => "http://127.0.0.1:9203/service", "AWS_ENDPOINT_URL" => "http://127.0.0.1:9204/all"}
      cases = [
        ["default paths", DEFAULT + KEYS, "", {"AWS_CONFIG_FILE" => nil, "AWS_SHARED_CREDENTIALS_FILE" => nil}, answer],
        ["named profile", cfg, keys, named, answer("us-east-2", "127.0.0.1", "127.0.0.1", "/config/orchard/note", "keyfile")],
        ["bare named section", NAMED.sub("[profile orchard]", "[orchard]"), "", named,
         answer("us-west-1", "127.0.0.1", "127.0.0.1", "/config/orchard/note")],
        ["profile section whitespace", NAMED.sub("profile orchard", "profile\torchard"), NAMED_KEYS.sub("[orchard]", "[profile orchard]"), named,
         answer("us-east-2", "127.0.0.1", "127.0.0.1", "/config/orchard/note", "keyfile")],
        ["reopened default", DEFAULT + KEYS + "[profile default] # endpoint\nendpoint_url=http://127.0.0.1:9203/local\n", "", {},
         answer("us-east-1", "127.0.0.1", "127.0.0.1", "/local/orchard/note")],
        ["comment in setting", DEFAULT + KEYS + "use_dualstack_endpoint=true # fixture\n", "", {}, answer],
        ["named environment credentials", cfg, keys, named.merge(ENV_KEYS), answer("us-east-2", "127.0.0.1", "127.0.0.1", "/config/orchard/note", "environment", "env-session")],
        ["explicit profile", cfg, keys, ENV_KEYS, answer("us-east-2", "127.0.0.1", "127.0.0.1", "/config/orchard/note", "keyfile")],
        ["explicit keys", cfg, keys, ENV_KEYS, answer("us-east-2", "127.0.0.1", "127.0.0.1", "/config/orchard/note", "argument", "arg-session")],
        ["partial shared keys", DEFAULT + KEYS, "[default]\naws_access_key_id=partial\n", {}, answer],
        ["config opt-out", DEFAULT + "services=unresolved\n", DEFAULT + KEYS, {"AWS_SDK_CONFIG_OPT_OUT"=>"1"}, answer],
        ["regional symbol", DEFAULT + KEYS, "", {}, answer("us-east-1", "s3.us-east-1.amazonaws.com", "s3.us-east-1.amazonaws.com", "/orchard/note", "profile", "leaf", false, false, "regional")],
        ["precedence of region", DEFAULT + KEYS, "", {"AWS_REGION"=>"eu-west-2", "AWS_DEFAULT_REGION"=>"us-west-1"}, answer("eu-west-2", "s3.eu-west-2.amazonaws.com")],
        ["service environment", service, "", env_urls, answer("us-east-1", "127.0.0.1", "127.0.0.1", "/service/orchard/note")],
        ["global environment", service, "", env_urls.reject { |k,_| k.end_with?("_S3") }, answer("us-east-1", "127.0.0.1", "127.0.0.1", "/all/orchard/note")],
        ["explicit endpoint", service, "", env_urls, answer("us-east-1", "127.0.0.1", "127.0.0.1", "/constructor/orchard/note")],
        ["skip configured endpoints", service, "", env_urls, answer],
        ["flags in config", DEFAULT + KEYS + FLAGS, "", {}, flags],
        ["flags in credentials", DEFAULT + KEYS, "[default]\n" + FLAGS, {}, flags],
        ["credentials override flags", DEFAULT + KEYS + FLAGS, "[default]\n" + FLAGS.gsub("true", "false").sub("regional\n", "legacy\n"), {}, answer],
        ["environment overrides flags", DEFAULT + KEYS + FLAGS, "", {"AWS_USE_FIPS_ENDPOINT"=>"false", "AWS_USE_DUALSTACK_ENDPOINT"=>"false", "AWS_S3_US_EAST_1_REGIONAL_ENDPOINT"=>"legacy"}, answer],
        ["explicit flags", DEFAULT + KEYS + FLAGS, "", {"AWS_USE_DUALSTACK_ENDPOINT"=>"true"}, answer("us-east-1", "s3.us-east-1.amazonaws.com", "s3.us-east-1.amazonaws.com", "/orchard/note", "profile", "leaf", false, false, "regional")],
        ["unselected provider", DEFAULT + KEYS + "[profile unused]\ncredential_process=unused-fixture\n", "", {}, answer],
        ["unused profile provider", DEFAULT + "role_arn=orchard\nsource_profile=unused\n", "", ENV_KEYS, answer("us-east-1", "s3.amazonaws.com", "s3.amazonaws.com", "/orchard/note", "environment", "env-session")],
        ["static before process", DEFAULT + KEYS + "credential_process=unused-fixture\n", "", {}, answer],
        ["services", service, "", {}, answer("us-east-1", "127.0.0.1", "127.0.0.1", "/from-services/orchard/note")],
        ["missing services", DEFAULT + KEYS + "services=unresolved\n", "", {}, "services"],
        ["SSO", DEFAULT + KEYS + "sso_session=canopy\n", "", {}, "SSO"],
        ["external process", DEFAULT + "credential_process=unused-fixture\n", "", {}, "credential_process"],
        ["role", DEFAULT + "role_arn=orchard\nsource_profile=source\n" + KEYS, "", {}, "role_arn"],
        ["explicit profile provider", DEFAULT + "role_arn=orchard\nsource_profile=source\n", "", ENV_KEYS, "role_arn"],
        ["metadata", DEFAULT, "", {"AWS_EC2_METADATA_DISABLED"=>nil}, selected_provider("instance metadata", "InstanceProfileCredentials")],
        ["container", DEFAULT, "", {"AWS_CONTAINER_CREDENTIALS_RELATIVE_URI"=>"/fixture"}, selected_provider("container credentials", "ECSCredentials")],
        ["unused token file", DEFAULT + KEYS, "", {"AWS_WEB_IDENTITY_TOKEN_FILE"=>File.join(dir, "unused")}, answer],
        ["web identity", DEFAULT + KEYS, "", {"AWS_WEB_IDENTITY_TOKEN_FILE"=>File.join(dir, "unused"), "AWS_ROLE_ARN"=>"orchard"},
         selected_provider("AWS_WEB_IDENTITY_TOKEN_FILE", "AssumeRoleWebIdentityCredentials")]
      ]
      cases.concat(setting_cases(dir, ruby))
      require_relative "../aws-s3/shapes"
      keys_read = Aws::S3::Shapes::PROFILE_KEYS
      supported = %w[region ca_bundle retry_mode max_attempts correct_clock_skew request_checksum_calculation
                     response_checksum_validation ignore_configured_endpoint_urls use_fips_endpoint use_dualstack_endpoint
                     s3_us_east_1_regional_endpoint]
      (keys_read - supported).each do |key|
        cases << ["selected " + key, DEFAULT + KEYS + key + "=fixture\n", "", {}, key]
      end
      commands = {"CRuby" => [ruby, "-I" + Conformance::ROOT, SOURCE], "Spinel" => [bin]}
      commands["gem"] = [ruby, "-r" + File.join(__dir__, "provider_selection"), SOURCE] if oracle
      cases.each do |name, cc, kc, env, expected|
        default_files = name == "default paths"
        commands.each do |runtime, cmd|
          next if runtime == "gem" && expected.is_a?(String)
          File.write(default_files ? File.join(dir, ".aws/config") : config, cc)
          File.write(default_files ? File.join(dir, ".aws/credentials") : credentials, kc)
          wanted = expected.is_a?(Hash) ? expected.fetch(runtime == "gem" ? :sdk : :refusal) : expected
          out, err, status = Open3.capture3(base.merge(env), *cmd, name)
          raise "#{name}/#{runtime}: #{err.lines.first(2).join}" unless status.success?
          got = JSON.parse(out)
          ok = wanted.is_a?(String) ? (got.first == "Aws::Errors::UnsupportedConfigurationError" && got.last.include?(wanted)) : got == wanted
          raise "#{name}/#{runtime}: expected #{wanted.inspect}, got #{got.inspect}" unless ok
        end
      end
      File.write(credentials, "")
      check_transfers(dir, commands, base, config)
      puts "profile transfers PASS (8 loopback TLS cases per client)"
      puts "profiles PASS (#{cases.size} isolated profile and provider cases)"
    end
  end
end

ProfileContracts.run(ARGV.delete("--gem")) if $PROGRAM_NAME == __FILE__
