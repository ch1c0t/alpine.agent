private def build_iso(context, arguments) : Nil
  path = iso_config_path(arguments)
  validate_iso_command(path)
  window = "iso-build"
  command = "alpine.vm.image #{shell_quote(path)}"
  error = IO::Memory.new
  status = Process.run("tmux", [
    "new-window", "-d", "-t", "alpine", "-n", window, command
  ], output: Process::Redirect::Close, error: error)
  unless status.success?
    message = error.to_s.strip
    raise message unless message.empty?
    raise "Could not create tmux window '#{window}'"
  end
  context.puts("ISO build started in tmux window '#{window}'.")
  context.puts(
    "Follow its output with: tmux select-window -t alpine:#{window}"
  )
end

private def validate_iso_command(path : String) : Nil
  error = IO::Memory.new
  status = Process.run("alpine.vm.image", ["validate", path],
    output: Process::Redirect::Close, error: error)
  return if status.success?
  message = error.to_s.strip
  raise message.empty? ? "ISO configuration validation failed" : message
end

private def shell_quote(value : String) : String
  "'" + value.gsub("'", "'\\''") + "'"
end
