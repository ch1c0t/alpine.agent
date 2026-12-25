def write(path : String, content : String) : Nil
  UNIXSocket.open(@socket_path) do |socket|
    synchronize(socket)
    handle = request(socket, "guest-file-open", {
      "path" => JSON::Any.new(path),
      "mode" => JSON::Any.new("w"),
    }).as_i64
    begin
      write_content(socket, handle, content)
    ensure
      request(socket, "guest-file-close", {
        "handle" => JSON::Any.new(handle),
      })
    end
  end
end

private def write_content(
  socket : UNIXSocket, handle : Int64, content : String
) : Nil
  data = request(socket, "guest-file-write", {
    "handle" => JSON::Any.new(handle),
    "buf-b64" => JSON::Any.new(Base64.strict_encode(content.to_slice)),
  }).as_h
  count = data["count"]?.try(&.as_i) || 0_i64
  raise "Incomplete QEMU Guest Agent file transfer" unless
    count == content.bytesize.to_i64
end
