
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
      ensure_iso_guest
      context.puts("Updating alpine.iso source on the host...")
      revision = @agent.update_iso_source(
        arguments.first?
      ) do |_stream, chunk|
        context.write(chunk)
      end
      context.puts(
        "Built and installed alpine.iso #{revision} in Alpine guest."
      )
    else
      usage = "Usage: iso update | "
      usage += "iso validate CONFIG.yml | "
      usage += "iso build CONFIG.yml"
      raise ArgumentError.new(usage)
    end
  end
end
private def ensure_iso_guest : Nil
  return if @agent.guest_provisioned?
  message = "Guest bootstrap is running; retry when it finishes"
  raise message unless @agent.bootstrap
end
