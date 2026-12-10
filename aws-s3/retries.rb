# frozen_string_literal: true

module Aws
  module S3
    # The SDK applies the attempt limit per operation, but charges failed
    # retries to one quota shared by operations on the same client.
    class RetryPolicy
      def initialize(config)
        @config = config
        @legacy = config.retry_mode == "legacy"
        @modern = ENV["AWS_NEW_RETRIES_2026"].to_s.downcase == "true"
        @quota = 500
        @lock = Mutex.new
        @limiter = AdaptiveRate.new if config.retry_mode == "adaptive"
        @clock_offsets = {}
      end

      def signing_time(host)
        Time.now + @lock.synchronize { @clock_offsets.fetch(host, 0) }
      end

      def correct_clock(code, headers, host)
        return false unless Shapes::CLOCK_ERRORS.include?(code) && headers["date"]
        correction = Time.httpdate(headers["date"]).to_i - Time.now.to_i
        return false unless correction.abs > 300
        @lock.synchronize { @clock_offsets[host] = correction } if !@legacy && @config.correct_clock_skew
        true
      rescue ArgumentError
        false
      end

      def before_send
        @limiter.acquire if @limiter
      end

      def record(throttled)
        @limiter.record(throttled) if @limiter
      end

      def success(cost)
        record(false)
        return if @legacy
        @lock.synchronize { @quota = [500, @quota + cost].min }
      end

      def throttled?(code, status)
        status == 429 || Shapes::THROTTLE_CODES.include?(code) || code.match?(/throttl/i)
      end

      def checkout(network, throttled)
        return 1 if @legacy
        cost = if @modern
                 throttled ? 5 : 14
               else
                 network ? 10 : 5
               end
        @lock.synchronize do
          amount = @quota >= cost ? cost : 0
          @quota -= amount
          amount
        end
      end

      def backoff(attempt, throttled, retry_after)
        exponent = 2.0 ** (attempt - 1)
        if @legacy
          sleep(0.3 * exponent)
        elsif @modern
          delay = rand * [exponent * (throttled ? 1.0 : 0.05), 20.0].min
          delay = [delay, [retry_after.to_f / 1000, delay + 5].min].max if retry_after
          sleep(delay)
        else
          sleep([20.0, rand * exponent].min)
        end
      end
    end

    # Adaptive mode measures completed requests in half-second buckets.
    # The first throttle enables a CUBIC-controlled token bucket per client.
    class AdaptiveRate
      def initialize
        @lock = Mutex.new
        @enabled = false
        @balance = 0.0
        @rate = 0.5
        @capacity = 1.0
        @peak = @measured = 0.0
        @updated = @cut = @sample = now
        @count = 0
      end

      def acquire
        loop do
          wait = @lock.synchronize do
            return unless @enabled
            refill(now)
            if @balance >= 1
              @balance -= 1
              return
            end
            (1 - @balance) / @rate
          end
          sleep(wait)
        end
      end

      def record(throttled)
        @lock.synchronize do
          time = now
          bucket = (time * 2).floor / 2.0
          @count += 1
          if bucket > @sample
            @measured = 0.8 * @count / (bucket - @sample) + 0.2 * @measured
            @sample = bucket
            @count = 0
          end
          refill(time)
          if throttled
            @peak = @enabled ? [@rate, @measured].min : @measured
            @enabled = true
            @cut = time
            next_rate = 0.7 * @peak
          else
            recovery = (0.75 * @peak) ** (1.0 / 3)
            next_rate = @peak + 0.4 * ((time - @cut - recovery) ** 3)
          end
          rate = [next_rate, 2 * @measured].min
          @rate = [0.5, rate].max
          @capacity = [1.0, rate].max
          @balance = [@balance, @capacity].min
        end
      end

      private

      def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)

      def refill(time)
        @balance = [@capacity, @balance + (time - @updated) * @rate].min
        @updated = time
      end
    end
  end
end
