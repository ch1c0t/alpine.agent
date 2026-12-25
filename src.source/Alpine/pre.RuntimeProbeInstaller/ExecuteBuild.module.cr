private def execute_build(
  &on_output : Symbol, String ->
) : Nil
  script = File.join(@guest_directory, "source",
    "build-alpine-runtime-probe.sh")
  command = "sh '#{script}' '#{@guest_directory}'"
  @guest_agent.execute_streaming(
    command, 1800.seconds
  ) do |stream, chunk|
    record(stream, chunk, &on_output)
  end
end
