def run(
  config_path : String,
  destination : String,
  &on_status : String ->
) : Nil
  log_path = File.join(@run.directory, "mkiso-build.log")
  File.write(log_path, "[agent] mkiso started\n")
  Alpine::ISOBuildWindow.new(log_path, "tmux", "mkiso-build").start
  execute_build(config_path, destination, log_path, &on_status)
end

private def execute_build(
  config : String,
  destination : String,
  log_path : String,
  &on_status : String ->
) : Nil
  File.open(log_path, "a") do |log|
    on_status.call("Validating ISO configuration in guest...")
    @provisioner.validate(config) { |s, c| write_output(log, s, c) }
    on_status.call("Building ISO in Alpine guest...")
    stage = @provisioner.build_to_shared(config) do |s, c|
      write_output(log, s, c)
    end
    on_status.call("Copying ISO to host...")
    copy_iso(stage, destination)
    log.puts("[agent] ISO saved to #{destination}")
  end
  on_status.call("ISO saved: #{destination}")
rescue error
  File.open(log_path, "a") { |log| log.puts("[agent] Failed: #{error}") }
  raise error
end
