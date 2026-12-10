# frozen_string_literal: true

require "base64"
require "open3"
require "securerandom"
require "tmpdir"
require "uri"

module MinioLab
  IMAGE = "minio/minio@sha256:14cea493d9a34af32f524e538b8346cf79f3321eff8e708c1e2960462bd8936e"

  def self.run(*args)
    text, status = Open3.capture2e(*args)
    raise "#{args.grep(String).first(2).join(' ')} failed (#{status.exitstatus}): #{text.strip[0, 400]}" unless status.success?
    text.strip
  end

  def self.with_server
    File.open(ENV.fetch("S3_DOCKER_LOCK"), "r") do |lock|
      warn "Waiting for the Docker lock"
      lock.flock(File::LOCK_EX)
      Dir.mktmpdir("s3pkg-") do |dir|
        certs = File.join(dir, "certs")
        Dir.mkdir(certs)
        ca = File.join(dir, "ca.crt")
        key = File.join(dir, "ca.key")
        run("openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", key, "-out", ca,
            "-days", "2", "-subj", "/CN=River Test CA", "-addext", "basicConstraints=critical,CA:TRUE")
        unknown = File.join(dir, "unknown.crt")
        run("openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", File.join(dir, "unknown.key"),
            "-out", unknown, "-days", "2", "-subj", "/CN=Alder Test CA", "-addext", "basicConstraints=critical,CA:TRUE")
        csr = File.join(dir, "server.csr")
        run("openssl", "req", "-newkey", "rsa:2048", "-nodes", "-keyout", File.join(certs, "private.key"),
            "-out", csr, "-subj", "/CN=localhost")
        ext = File.join(dir, "extensions")
        File.write(ext, "subjectAltName=DNS:localhost\nextendedKeyUsage=serverAuth\n")
        run("openssl", "x509", "-req", "-in", csr, "-CA", ca, "-CAkey", key, "-CAcreateserial",
            "-out", File.join(certs, "public.crt"), "-days", "2", "-extfile", ext)
        name = "s3pkg-" + SecureRandom.hex(6)
        network = name + "-net"
        env = {"MINIO_ROOT_USER" => SecureRandom.hex(10), "MINIO_ROOT_PASSWORD" => SecureRandom.hex(32),
               "MINIO_KMS_SECRET_KEY" => "river:" + Base64.strict_encode64(SecureRandom.random_bytes(32))}
        run("docker", "network", "create", network)
        begin
          container = run(env, "docker", "create", "--pull=never", "--name", name, "--network", network,
                          "-p", "127.0.0.1::9000", "--tmpfs", "/data:rw,size=1073741824",
                          "--mount", "type=bind,source=#{certs},target=/root/.minio/certs,readonly",
                          "-e", "MINIO_ROOT_USER", "-e", "MINIO_ROOT_PASSWORD", "-e", "MINIO_BROWSER=off", "-e", "MINIO_KMS_SECRET_KEY",
                          IMAGE, "server", "/data", "--address", ":9000")
          run("docker", "start", container)
          published = run("docker", "port", name, "9000/tcp")
          port = Integer(published.match(/\A127\.0\.0\.1:(\d+)\z/)[1])
          url = "https://localhost:#{port}"
          ready = 60.times.any? do
            system("curl", "--noproxy", "*", "--silent", "--fail", "--max-time", "2",
                   "--cacert", ca, url + "/minio/health/live", out: File::NULL, err: File::NULL) || (sleep(0.5); false)
          end
          raise "MinIO did not become ready" unless ready
          warn "MinIO ready on loopback HTTPS (#{name})"
          yield({"AWS_ACCESS_KEY_ID" => env.fetch("MINIO_ROOT_USER"), "AWS_SECRET_ACCESS_KEY" => env.fetch("MINIO_ROOT_PASSWORD"),
                 "AWS_SESSION_TOKEN" => nil, "AWS_CA_BUNDLE" => ca, "S3_ENDPOINT" => url, "S3_DIR" => dir, "S3_UNKNOWN_CA" => unknown,
                 "AWS_EC2_METADATA_DISABLED" => "true", "NO_PROXY" => "localhost,127.0.0.1", "no_proxy" => "localhost,127.0.0.1"})
        ensure
          begin
            run("docker", "rm", "-f", container) if container
          ensure
            run("docker", "network", "rm", network)
            warn "Removed lab network #{network}"
          end
        end
      end
    end
  end
end
