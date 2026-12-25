private def synchronize(socket : UNIXSocket) : Nil
  id = Random.rand(1..Int32::MAX)
  result = request(socket, "guest-sync", {"id" => JSON::Any.new(id)})
  raise "QEMU Guest Agent synchronization failed" unless
    result.as_i == id
end

private def request(
  socket : UNIXSocket,
  command : String,
  arguments : Hash(String, JSON::Any)? = nil
) : JSON::Any
  payload = {"execute" => JSON::Any.new(command)}
  payload["arguments"] = JSON::Any.new(arguments) if arguments
  socket.puts(payload.to_json)
  line = socket.gets || raise "QEMU Guest Agent disconnected"
  data = JSON.parse(line).as_h
  raise "QEMU Guest Agent error: #{data["error"]}" if data["error"]?
  data["return"]? || raise "QEMU Guest Agent response has no return"
end
