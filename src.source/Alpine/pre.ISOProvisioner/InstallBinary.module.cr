private def install_builder_command(
  &on_output : Symbol, String ->
) : Nil
  @apk_installer.install(
    "alpine-iso", "ch1c0t/alpine.iso", "0.1.0", &on_output
  )
end
