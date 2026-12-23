def validate(
  config_path : String,
  &on_output : Symbol, String ->
) : Nil
  guest_config = transfer_config(config_path)
  command = [
    install_builder_command,
    "alpine.iso validate #{shell_quote(guest_config)}",
  ].join("\n")
  @guest_agent.execute_streaming(command, 1800.seconds, &on_output)
end

def build(
  config_path : String,
  &on_output : Symbol, String ->
) : Nil
  guest_config = transfer_config(config_path)
  @guest_agent.execute_streaming(
    build_command(guest_config), 3600.seconds, &on_output
  )
end

private def build_command(guest_config : String) : String
  [
    install_builder_command,
    build_tools_command,
    "alpine.iso build #{shell_quote(guest_config)}",
  ].join("\n")
end
