private def validate_iso(context, arguments) : Nil
  path = iso_config_path(arguments)
  output = IO::Memory.new
  error = IO::Memory.new
  status = Process.run(
    "alpine.vm.image", ["validate", path],
    output: output, error: error
  )
  unless status.success?
    message = error.to_s.strip
    raise message.empty? ? "ISO configuration validation failed" : message
  end
  context.write(output.to_s)
end

private def iso_config_path(arguments) : String
  unless arguments.size == 1
    raise ArgumentError.new("Usage: iso validate CONFIG.yml")
  end
  path = File.expand_path(arguments.first)
  raise "YAML file not found: #{path}" unless File.file?(path)
  path
end
