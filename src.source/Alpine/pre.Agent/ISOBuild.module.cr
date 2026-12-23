include ISOBuildExecution

def start_iso_build(config_path : String) : Nil
  @iso_build_mutex.synchronize do
    raise "An ISO build is already running" if @iso_build_running
    @iso_build_running = true
  end
  log_path = File.join(@run.directory, "iso-build.log")
  File.write(log_path, "")
  Alpine::ISOBuildWindow.new(log_path).start
  spawn { perform_iso_build(config_path, log_path) }
rescue error
  set_iso_build_running(false)
  raise error
end

def iso_build_running? : Bool
  @iso_build_mutex.synchronize { @iso_build_running }
end

private def set_iso_build_running(value : Bool) : Nil
  @iso_build_mutex.synchronize { @iso_build_running = value }
end
