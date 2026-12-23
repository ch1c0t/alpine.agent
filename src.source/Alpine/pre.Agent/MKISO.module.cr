def mkiso(
  config_path : String,
  destination : String,
  &on_status : String ->
) : Nil
  @iso_build_mutex.synchronize do
    raise "An ISO build is already running" if @iso_build_running
    @iso_build_running = true
  end
  begin
    Alpine::MKISOBuilder.new(@run, @iso_provisioner)
      .run(config_path, destination, &on_status)
  ensure
    @iso_build_mutex.synchronize { @iso_build_running = false }
  end
end
