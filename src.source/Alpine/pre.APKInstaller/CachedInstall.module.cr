private def install_cached(
  name : String,
  apk : String,
  path : String,
  &on_output : Symbol, String ->
) : Nil
  command = install_command(name, apk)
  @guest_agent.execute_streaming(
    command, 1800.seconds
  ) do |stream, chunk|
    record(path, stream, chunk, &on_output)
  end
end
