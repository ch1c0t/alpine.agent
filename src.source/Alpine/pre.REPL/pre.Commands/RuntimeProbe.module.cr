private def register_runtime_probe(repl) : Nil
  repl.on_command("runtime-probe") do |context, arguments|
    action = arguments.shift?
    valid = action == "install" && arguments.empty?
    unless valid
      raise ArgumentError.new("Usage: runtime-probe install")
    end
    ensure_binary_guest
    context.puts("Installing static Rust runtime probe...")
    @agent.install_runtime_probe do |_stream, chunk|
      context.write(chunk)
    end
    context.puts("Installed: #{@agent.runtime_probe_binary_path}")
    context.puts("Install log: #{@agent.runtime_probe_log_path}")
  end
end
