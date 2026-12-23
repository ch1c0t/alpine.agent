private def perform_iso_build(
  config_path : String,
  log_path : String
) : Nil
  File.open(log_path, "a") do |log|
    @iso_provisioner.build(config_path) do |stream, chunk|
      log << "[#{stream}] " << chunk
      log.flush
    end
    log << "\n[agent] ISO build completed.\n"
  end
rescue error
  File.open(log_path, "a") do |log|
    log << "\n[agent] ISO build failed: #{error.message}\n"
  end
ensure
  set_iso_build_running(false)
end
