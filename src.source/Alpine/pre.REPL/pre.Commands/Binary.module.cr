private def register_binary(repl) : Nil
  repl.on_command("binary") do |context, arguments|
    action = arguments.shift?
    case action
    when "list"
      raise ArgumentError.new("Usage: binary list") unless
        arguments.empty?
      @agent.binary_definitions.each do |binary|
        context.puts(binary.name)
      end
    when "update"
      update_binary_command(context, arguments)
    else
      raise ArgumentError.new(
        "Usage: binary list | binary update NAME [SOURCE_PATH]"
      )
    end
  end
end

private def register_cmdd_update(repl) : Nil
  repl.on_command("cmdd") do |context, arguments|
    action = arguments.shift?
    raise ArgumentError.new("Usage: cmdd update [SOURCE_PATH]") unless
      action == "update"
    update_binary_command(context, arguments, "cmdd")
  end
end
