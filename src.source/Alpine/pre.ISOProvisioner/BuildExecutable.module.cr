
def install_builder(
  &on_output : Symbol, String ->
) : Nil
  @guest_agent.execute_streaming(
    install_builder_command, 1800.seconds, &on_output
  )
end
