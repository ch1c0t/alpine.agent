private def register_iso(repl) : Nil
  repl.on_command("iso") do |context, arguments|
    action = arguments.shift?
    case action
    when "validate"
      validate_iso(context, arguments)
    when "build"
      build_iso(context, arguments)
    when "update"
      update_binary_command(context, arguments, "alpine.iso")
    else
      usage = "Usage: iso update | "
      usage += "iso validate CONFIG.yml | "
      usage += "iso build [CONFIG.yml]"
      raise ArgumentError.new(usage)
    end
  end
end

private def ensure_iso_guest : Nil
  ensure_binary_guest
end
