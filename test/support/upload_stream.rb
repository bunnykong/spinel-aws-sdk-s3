require "stringio"

class OrchardStream
  attr_reader :reads

  def initialize
    @io = StringIO.new("sample")
    @reads = 0
  end

  def read(*args)
    @reads += 1
    @io.read(*args)
  end

  def rewind = @io.rewind
  def pos = @io.pos
end

class SizedOrchardStream < OrchardStream
  def size = 6
end
