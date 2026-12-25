private def register_package_management(repl) : Nil
  repl.on_command("add") do |context, arguments|
    package_command(context, arguments, false)
  end
  repl.on_command("update") do |context, arguments|
    package_command(context, arguments, true)
  end
end

private def package_command(context, arguments, update : Bool) : Nil
  name = arguments.shift?
  raise ArgumentError.new("Package name required") unless name
  raise ArgumentError.new("Usage: #{update ? "update" : "add"} NAME") unless
    arguments.empty?
  ensure_binary_guest
  action = update ? "Updating" : "Adding"
  context.puts("#{action} #{name}...")
  callback = ->(stream : Symbol, chunk : String) {
    context.write(chunk)
  }
  if update
    @agent.update_package(name, &callback)
  else
    @agent.add_package(name, &callback)
  end
  context.puts("#{name} is installed in the Alpine guest.")
end
