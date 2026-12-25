private def install_builder_command(
  &on_output : Symbol, String ->
) : Nil
  @apk_installer.install(
    "alpine-iso", BINARY, "0.1.0", &on_output
  )
end
