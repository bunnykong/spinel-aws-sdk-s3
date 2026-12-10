# frozen_string_literal: true

require "base64"
require "openssl"
require "zlib"

module Aws
  module S3
    class Checksum
      attr_reader :name
      PRIORITY = %w[CRC32 CRC32C CRC64NVME SHA1 SHA256].freeze

      # Keep the reflected remainder in two 32-bit words so CRC64 never
      # depends on the runtime's representation of unsigned 64-bit integers.
      def self.table(high_polynomial, low_polynomial)
        Array.new(256) do |byte|
          high = 0
          low = byte
          8.times do
            odd = (low & 1) == 1
            low = (low >> 1) | ((high & 1) << 31)
            high >>= 1
            if odd
              high ^= high_polynomial
              low ^= low_polynomial
            end
          end
          [high, low]
        end
      end

      CRC32C = table(0, 0x82f63b78)
      CRC64 = table(0x9a6c9329, 0xac4bc9b5)

      def initialize(name)
        @name = name
        @high = name == "CRC64NVME" ? 0xffffffff : 0
        @low = name == "CRC32" ? 0 : 0xffffffff
        @digest = nil
        case name
        when "SHA1", "SHA256" then @digest = OpenSSL::Digest.new(name)
        when "CRC32", "CRC32C", "CRC64NVME"
        else raise ArgumentError, "unsupported checksum algorithm #{name.inspect}; supply the checksum header"
        end
      end

      def update(bytes)
        if @digest
          @digest.update(bytes)
        elsif @name == "CRC32"
          @low = Zlib.crc32(bytes, @low)
        else
          table = @name == "CRC32C" ? CRC32C : CRC64
          bytes.each_byte do |byte|
            upper, lower = table[(@low ^ byte) & 255]
            @low = (@low >> 8) ^ ((@high & 255) << 24) ^ lower
            @high = (@high >> 8) ^ upper
          end
        end
      end

      def encoded
        bytes = if @digest
                  @digest.digest
                elsif @name == "CRC64NVME"
                  [@high ^ 0xffffffff, @low ^ 0xffffffff].pack("NN")
                else
                  [@name == "CRC32" ? @low : @low ^ 0xffffffff].pack("N")
                end
        Base64.strict_encode64(bytes)
      end
    end
  end
end
