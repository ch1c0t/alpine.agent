private def register_commands(repl) : Nil
  repl.on_command("iso") do |context, arguments|
    action = arguments.shift?
    unless action == "update" && arguments.empty?
      raise ArgumentError.new("Usage: iso update")
    end
    context.puts("Updating alpine.iso on the host...")
    builder = Alpine::ISOSourceBuilder.new(@shared_path)
    revision = builder.update do |output|
      context.write(output)
    end
    context.puts("Host alpine.iso updated to #{revision}.")
  end
end
