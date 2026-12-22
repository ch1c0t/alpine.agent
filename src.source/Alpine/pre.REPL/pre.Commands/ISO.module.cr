include Validate
include Build

private def register_iso(repl) : Nil
  repl.on_command("iso") do |context, arguments|
    action = arguments.shift?
    case action
    when "validate"
      validate_iso(context, arguments)
    when "build"
      build_iso(context, arguments)
    else
      raise ArgumentError.new(
        "Usage: iso validate CONFIG.yml | iso build CONFIG.yml"
      )
    end
  end
end
