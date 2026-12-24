private def update_iso_builder(context, arguments) : Nil
  raise ArgumentError.new("Usage: iso update") unless arguments.empty?
  context.puts("Updating alpine.iso on the host...")
  revision = @agent.update_iso_builder do |output|
    context.write(output)
  end
  context.puts("Host alpine.iso updated to #{revision}.")
end
