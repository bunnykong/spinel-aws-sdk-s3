# frozen_string_literal: true

require "net/http"
require "openssl"
require "base64"
require "uri"

module Aws
  def self.empty_connection_pools!
    S3::ConnectionPool.pools.each { |pool| pool.empty! }
    nil
  end

  module S3
    # Keep only transport settings in the registry. Clients with different
    # signing credentials may share a connection, but never a signed request.
    class ConnectionPool
      LOCK = Mutex.new

      def self.for(config)
        key = [config.http_proxy.to_s.dup, config.http_open_timeout || 15, config.http_read_timeout || 60,
               config.http_idle_timeout || 5, config.http_continue_timeout, config.ssl_verify_peer,
               config.ssl_ca_bundle&.dup, config.ssl_ca_store, config.ssl_timeout,
               config.ssl_ca_directory&.dup, config.ssl_cert, config.ssl_key]
        LOCK.synchronize do
          @pools ||= {}
          @pools[key] ||= new(key)
        end
      end

      def self.pools
        LOCK.synchronize { (@pools || {}).values }
      end

      def initialize(key)
        proxy, @open, @read, @idle, @continue, @verify, @bundle, @store, @ssl_timeout, @directory, @cert, @key = key
        unless proxy.empty?
          @proxy = URI.parse(proxy)
          raise ArgumentError, "expected an HTTP proxy URI" unless @proxy.hostname && @proxy.scheme == "http"
        end
        @lock = Mutex.new
        @sessions = []
      end

      # Checkout is exclusive. Hold the mutex only for the idle list, never
      # through a connect, a request, or an application callback.
      def session_for(uri)
        http = @lock.synchronize do
          expire
          index = @sessions.index do |s|
            s.address == uri.hostname && s.port == uri.port && s.use_ssl? == (uri.scheme == "https")
          end
          @sessions.delete_at(index) if index
        end
        returned = false
        begin
          http ||= start_session(uri)
          http.read_timeout = @read
          http.continue_timeout = @continue || 1 if http.respond_to?(:continue_timeout=)
          http.last_used = nil
          yield http
          if http.last_used
            @lock.synchronize { @sessions << http }
            returned = true
          end
        ensure
          discard(http) if http && !returned
        end
        nil
      end

      def empty!
        @lock.synchronize do
          @sessions.each { |http| discard(http) }
          @sessions.clear
        end
        nil
      end

      private

      def discard(http)
        http.finish
      rescue IOError
        nil
      end

      def expire
        now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        @sessions.delete_if do |http|
          stale = now - http.last_used > @idle
          discard(http) if stale
          stale
        end
      end

      def start_session(uri)
        # Net::HTTP looks up http_proxy for both schemes.
        proxy = @proxy || URI.parse("http://#{uri.host}:#{uri.port}").find_proxy
        http = UploadConnection.new(uri.hostname, uri.port, nil)
        http.configure_proxy(proxy) if proxy
        http.open_timeout = @open
        http.read_timeout = @read
        http.keep_alive_timeout = @idle
        http.max_retries = 0
        if uri.scheme == "https"
          http.use_ssl = true
          http.ssl_timeout = @ssl_timeout
          http.verify_mode = @verify ? OpenSSL::SSL::VERIFY_PEER : OpenSSL::SSL::VERIFY_NONE
          configure_tls(http) if @verify
        end
        http.start
        http
      end

      def configure_tls(http)
        if (@directory || @cert || @key) && !http.respond_to?(:ca_path=)
          raise Aws::Errors::UnsupportedConfigurationError, "Net::HTTP lacks ssl_ca_directory, ssl_cert and ssl_key"
        end
        http.ca_path = @directory if @directory
        http.cert = @cert if @cert
        http.key = @key if @key
        if @bundle && @store && !http.respond_to?(:ca_file=)
          raise Aws::Errors::UnsupportedConfigurationError, "Net::HTTP cannot combine ssl_ca_store with ssl_ca_bundle"
        end
        if @bundle && @store
          http.ca_file = @bundle
        elsif @bundle
          http.cert_store = certificate_store
        end
        http.cert_store = @store if @store
      end

      # Temporary until Spinel supports ca_file= and Store#add_file (SPINEL-GAPS.md, 3).
      def certificate_store
        certs = File.binread(@bundle).scan(/-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----/m)
        raise OpenSSL::SSL::SSLError, "CA bundle contains no certificates" if certs.empty?
        store = OpenSSL::X509::Store.new
        certs.each { |pem| store.add_cert(OpenSSL::X509::Certificate.new(pem)) }
        store
      rescue SystemCallError, OpenSSL::X509::CertificateError, OpenSSL::X509::StoreError => error
        raise OpenSSL::SSL::SSLError, error.message
      end
    end
  end
end
