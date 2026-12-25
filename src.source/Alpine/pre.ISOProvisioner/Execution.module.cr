def validate(
  config_path : String,
  &on_output : Symbol, String ->
) : Nil
  guest_config = transfer_config(config_path)
  install_builder_command(&on_output)
  command = "alpine.iso validate #{shell_quote(guest_config)}"
  @guest_agent.execute_streaming(command, 1800.seconds, &on_output)
end

def build(
  config_path : String,
  &on_output : Symbol, String ->
) : Nil
  guest_config = transfer_config(config_path)
  install_builder_command(&on_output)
  @guest_agent.execute_streaming(
    "alpine.iso build #{shell_quote(guest_config)}",
    3600.seconds, &on_output
  )
end

private def shell_quote(value : String) : String
  "'" + value.gsub("'", "'\\''") + "'"
end
