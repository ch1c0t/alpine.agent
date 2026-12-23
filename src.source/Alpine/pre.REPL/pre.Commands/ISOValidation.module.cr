private def validate_iso(context, arguments) : Nil
  path = iso_config_path(arguments)
  ensure_iso_guest
  @agent.validate_iso(path) do |_stream, chunk|
    context.write(chunk)
  end
  context.puts("ISO configuration is valid in the Alpine guest.")
end

private def iso_config_path(arguments) : String
  unless arguments.size == 1
    raise ArgumentError.new("Usage: iso validate CONFIG.yml")
  end
  path = File.expand_path(arguments.first)
  raise "YAML file not found: #{path}" unless File.file?(path)
  path
end
