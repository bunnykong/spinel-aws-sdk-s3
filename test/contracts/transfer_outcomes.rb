require_relative "../conformance/common"
params = {bucket: "bucket",key: "record"}
%w[wildcard list single with-etag weak bare tag-list none].each do |kind|
  ["block","file"].each do |dest|
    name = "validator-#{kind}-#{dest}"
    cond = {"wildcard"=>"*", "list"=>'"old", "new"', "single"=>'"old"', "with-etag"=>"*"}[kind]
    args = params.dup
    args[:if_match] = cond if cond
    path = File.join(ENV.fetch("S3_CASE_DIR"), name)
    args[:response_target] = path if dest == "file"
    buffer = +""
    begin
      r = peer_client(name, {max_attempts: 2}).get_object(args) { |chunk, _| buffer << chunk }
      answer = ["ok", r.etag]
    rescue StandardError => e
      answer = ["error",e.class.name]
    end
    puts JSON.generate([name,answer,dest == "file" ? File.binread(path) : buffer])
  end
end

["descriptor-zero","descriptor-half","file-terminal","memory-terminal","file-restart","memory-restart","file-redirect","memory-redirect"].each do |kind|
  name = "sink-" + kind
  path = File.join(ENV.fetch("S3_CASE_DIR"), name)
  io = if kind.start_with?("descriptor")
         fd = IO.sysopen(path, File::RDWR | File::TRUNC | File::CREAT, 0o600)
         IO.for_fd(fd)
       elsif kind.start_with?("file")
         File.open(path, "w+b")
       else
         StringIO.new(+"")
       end
  begin
    io.write("prior") if kind.start_with?("descriptor")
    io.rewind
    if kind.end_with?("redirect")
      io.write("previous value")
      io.seek(1)
    end
    begin
      r = peer_client(name, {max_attempts: 2}).get_object(params.merge(response_target: io))
      result = ["ok", r.body.equal?(io)]
    rescue StandardError => e
      result = ["error",e.class.name]
    end
    pos = io.pos
    io.rewind
    puts JSON.generate([name,result,pos,io.read])
  ensure
    io.close
  end
end

%w[redirect-query redirect-absent redirect-retry].each do |name|
  observe(name) do
    r = peer_client(name, {max_attempts: 2}).get_object(params)
    [r.body.read, r.context.retries]
  end
end
