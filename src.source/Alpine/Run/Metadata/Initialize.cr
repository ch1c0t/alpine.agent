def initialize(@run_id : String)
  @host_pid = Process.pid
  @started_at = Time.utc
  @finished_at = nil
  @status = "running"
  @bootstrap_status = "pending"
  @bootstrap_error = nil
  @iso_path = nil
  @disk_paths = [] of String
  @error = nil
end
