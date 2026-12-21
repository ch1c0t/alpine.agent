def execute(
  command : String,
  timeout : Time::Span = 30.seconds
) : Nil
  result = @interaction.execute(command, timeout)
  return if result.success?
  output = [result.stdout.strip, result.stderr.strip]
    .reject(&.empty?).join("\n")
  details = output.empty? ? "" : ": #{output}"
  message = "Guest command failed with exit code #{result.exit_code}"
  raise "#{message}#{details}"
end
