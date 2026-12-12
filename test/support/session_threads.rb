# frozen_string_literal: true

require_relative "../conformance/common"
require "timeout"

# Hold one lease while a second thread uses the same client. The second
# connection comes back first and should be checked out first.
client = peer_client("sessions")
ready = Queue.new
resume = Queue.new
Timeout.timeout(10) do
  worker = Thread.new do
    client.get_object(bucket: "orchard", key: "held") do |chunk, _headers|
      unless chunk.empty?
        ready << true
        resume.pop
      end
    end
  end
  ready.pop
  client.head_object(bucket: "orchard", key: "parallel")
  resume << true
  worker.value
  2.times { client.head_object(bucket: "orchard", key: "returned") }
end
