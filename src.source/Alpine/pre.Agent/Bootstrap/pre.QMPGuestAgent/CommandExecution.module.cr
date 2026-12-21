def execute(
  command : String,
  timeout : Time::Span = 30.seconds
) : Nil
  result = @interaction.execute(command, timeout)
  raise_command_failure(result)
end

def execute_streaming(
  command : String,
  timeout : Time::Span = 30.seconds,
  &on_output : Symbol, String ->
) : Nil
  result = @interaction.execute_streaming(command, timeout, &on_output)
  raise_command_failure(result)
end

private def raise_command_failure(result : QEMU::CommandResult) : Nil
  return if result.success?
  output = [result.stdout.strip, result.stderr.strip]
    .reject(&.empty?).join("\n")
  details = output.empty? ? "" : ": #{output}"
  message = "Guest command failed with exit code #{result.exit_code}"
  raise "#{message}#{details}"
end
