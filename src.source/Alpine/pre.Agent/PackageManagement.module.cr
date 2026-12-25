def add_package(
  name : String,
  &on_output : Symbol, String ->
) : Nil
  install_package(name, &on_output)
end

def update_package(
  name : String,
  &on_output : Symbol, String ->
) : Nil
  install_package(name, &on_output)
end

private def install_package(
  name : String,
  &on_output : Symbol, String ->
) : Nil
  binary = BinaryCatalog.fetch(name)
  @apk_installer.install(
    binary.package_name, binary, "0.1.0", &on_output
  )
end
