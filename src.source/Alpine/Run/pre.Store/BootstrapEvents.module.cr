def append_bootstrap_event(
  event : String,
  command : String? = nil,
  message : String? = nil
) : Nil
  line = JSON.build do |json|
    json.object do
      json.field "timestamp", timestamp
      json.field "event", event
      json.field "command", command
      json.field "message", message
    end
  end
  File.open(@bootstrap_log_path, "a") { |file| file.puts(line) }
end
