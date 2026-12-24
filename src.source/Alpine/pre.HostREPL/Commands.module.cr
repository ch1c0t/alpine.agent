private def register_commands(repl) : Nil
  repl.on_command("iso") do |context, arguments|
    action = arguments.shift?
    unless action == "update" && arguments.size <= 1
      raise ArgumentError.new("Usage: iso update [SOURCE_PATH]")
    end
    context.puts("Updating alpine.iso on the host...")
    builder = Alpine::ISOSourceBuilder.new(
      @shared_path, arguments.first?
    )
    revision = builder.update do |output|
      context.write(output)
    end
    context.puts("Host alpine.iso updated to #{revision}.")
  end
end
