private def build_iso(context, arguments) : Nil
  path = iso_config_path(arguments)
  validate_iso_command(path)
  window = "iso-build"
  command = "alpine.vm.image #{ShellQuote.escape(path)}"
  status = Process.run("tmux", [
    "new-window", "-d", "-t", "alpine", "-n", window, command
  ], output: Process::Redirect::Close, error: Process::Redirect::Pipe)
  unless status.success?
    raise "Could not create tmux window '#{window}'"
  end
  context.puts("ISO build started in tmux window '#{window}'.")
  context.puts("Follow its output with: tmux select-window -t alpine:#{window}")
end

private def validate_iso_command(path) : Nil
  output = IO::Memory.new
  error = IO::Memory.new
  status = Process.run(
    "alpine.vm.image", ["validate", path],
    output: output, error: error
  )
  return if status.success?
  message = error.to_s.strip
  raise message.empty? ? "ISO configuration validation failed" : message
end
