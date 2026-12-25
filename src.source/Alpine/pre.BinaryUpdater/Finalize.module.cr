private def finalize_package(
  builder : BinaryBuilder,
  ready : Bool,
  cached : Bool,
  writer : GuestFileWriter,
  key : AgentSigningKey,
  &on_output : Symbol, String ->
) : Nil
  if ready
    writer.write(
      Alpine::BinaryUpdater::PRIVATE_KEY_PATH, key.private_key
    )
    @guest_agent.execute(
      "chmod 600 '#{Alpine::BinaryUpdater::PRIVATE_KEY_PATH}'"
    )
    @guest_agent.execute_streaming(
      builder.sign_command, 1800.seconds, &on_output
    )
  elsif !cached
    raise "Agent APK build returned no completion marker"
  end
end
