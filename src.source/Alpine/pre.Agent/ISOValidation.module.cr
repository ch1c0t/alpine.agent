def validate_iso(
  config_path : String,
  &on_output : Symbol, String ->
) : Nil
  raise "An ISO build is already running" if iso_build_running?
  @iso_provisioner.validate(config_path, &on_output)
end
