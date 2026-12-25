private def register_binary(repl) : Nil
  repl.on_command("binary") do |context, arguments|
    action = arguments.shift?
    unless action == "list" && arguments.empty?
      raise ArgumentError.new("Usage: binary list")
    end
    @agent.binary_definitions.each do |binary|
      context.puts(binary.name)
    end
  end
end
