private def register_iso(repl) : Nil
  repl.on_command("iso") do |context, arguments|
    action = arguments.shift?
    case action
    when "validate"
      validate_iso(context, arguments)
    when "build"
      build_iso(context, arguments)
    when "update"
      unless arguments.size <= 1
        raise ArgumentError.new("Usage: iso update [SOURCE_PATH]")
      end
      context.puts("Updating alpine.iso on the host...")
      revision = @agent.update_iso_builder(arguments.first?) do |output|
        context.write(output)
      end
      context.puts("Host alpine.iso updated to #{revision}.")
    else
      usage = "Usage: iso validate CONFIG.yml | "
      usage += "iso build CONFIG.yml"
      raise ArgumentError.new(usage)
    end
  end
end

private def ensure_iso_guest : Nil
  return if @agent.guest_provisioned?
  message = "Guest provisioning is already running; "
  message += "retry when it completes"
  raise message unless @agent.bootstrap
end
