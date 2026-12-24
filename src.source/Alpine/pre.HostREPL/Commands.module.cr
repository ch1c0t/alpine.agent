
private def register_commands(repl) : Nil
  repl.on_command("iso") do |context, arguments|
    action = arguments.shift?
    unless action == "update" && arguments.size <= 1
      raise ArgumentError.new("Usage: iso update [SOURCE_PATH]")
    end
    context.puts("Updating alpine.iso source on the host...")
    updater = Alpine::ISOSourceUpdater.new(
      @shared_path, arguments.first?
    )
    revision = updater.update do |output|
      context.write(output)
    end
    context.puts(
      "Staged alpine.iso source #{revision} for guest-side compilation."
    )
  end
end
