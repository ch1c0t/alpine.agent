def build_to_shared(
  config_path : String,
  &on_output : Symbol, String ->
) : String
  guest_config = transfer_config(config_path)
  settings = Alpine::MKISOConfig.read(config_path)
  relative = File.join("alpine", "mkiso", @run.id)
  host_dir = File.join(@shared_path, relative)
  Dir.mkdir_p(host_dir)
  host_path = File.join(host_dir, "image.iso")
  guest_path = File.join("/mnt/shared", relative, "image.iso")
  guest_log = File.join("/mnt/shared", relative, "build.log")
  install_builder_command(&on_output)
  command = build_to_shared_command(
    guest_config, guest_path, guest_log, settings
  )
  @guest_agent.execute_streaming(command, 3600.seconds, &on_output)
  host_path
end
