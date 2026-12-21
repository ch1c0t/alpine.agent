private def send_keycodes(
  keycodes : Array(String),
  command : String
) : Nil
  keys = keycodes.map do |keycode|
    {"type" => "qcode", "data" => keycode}
  end
  payload = {"keys" => keys, "hold-time" => 50}.to_json
  response = @vm.execute_qmp("send-key", JSON.parse(payload).as_h)
  if error = response.as_h["error"]?
    message = "QEMU rejected input for #{command.inspect}"
    raise "#{message} (#{keycodes.inspect}): #{error}"
  end
  sleep 75.milliseconds
end
