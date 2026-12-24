private def update_binary_command(
  context, arguments, name : String? = nil
) : Nil
  name ||= arguments.shift?
  raise ArgumentError.new("Binary name required") unless name
  unless arguments.size <= 1
    raise ArgumentError.new("Usage: binary update NAME [SOURCE_PATH]")
  end
  ensure_binary_guest
  context.puts("Updating #{name} source on the host...")
  revision = @agent.update_binary(
    name, arguments.first?
  ) { |_stream, chunk| context.write(chunk) }
  context.puts("Built and installed #{name} #{revision} in Alpine guest.")
end

private def ensure_binary_guest : Nil
  return if @agent.guest_provisioned?
  message = "Guest bootstrap is running; retry when it finishes"
  raise message unless @agent.bootstrap
end
