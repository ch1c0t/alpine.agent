private def build_iso(context, arguments) : Nil
  unless arguments.size <= 1
    raise ArgumentError.new("Usage: iso build [CONFIG.yml]")
  end
  default = arguments.empty?
  path = default ? default_iso_build_config : iso_config_path(arguments)
  ensure_iso_guest
  @agent.validate_iso(path) do |_stream, chunk|
    context.write(chunk)
  end
  context.puts("ISO configuration is valid in the Alpine guest.")
  @agent.start_iso_build(path)
  context.puts("ISO build started in the Alpine guest.")
  if default
    name = Alpine::MKISOConfig.read(path).filename
    output = File.join(
      @agent.vm.shared_path, "alpine", "iso", "output", name
    )
    context.puts("ISO output will be saved to: #{output}")
  end
  context.puts(
    "Follow its output with: tmux select-window -t alpine:iso-build"
  )
end
