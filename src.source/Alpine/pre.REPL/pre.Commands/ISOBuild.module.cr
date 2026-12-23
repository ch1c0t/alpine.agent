private def build_iso(context, arguments) : Nil
  path = iso_config_path(arguments)
  ensure_iso_guest
  @agent.validate_iso(path) do |_stream, chunk|
    context.write(chunk)
  end
  context.puts("ISO configuration is valid in the Alpine guest.")

  @agent.start_iso_build(path)
  context.puts("ISO build started in the Alpine guest.")
  context.puts(
    "Follow its output with: tmux select-window -t alpine:iso-build"
  )
end
