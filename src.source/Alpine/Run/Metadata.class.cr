@run_id : String
@host_pid : Int64
@started_at : Time
@finished_at : Time?
@status : String
@bootstrap_status : String
@bootstrap_error : String?
@iso_path : String?
@disk_paths : Array(String)
@error : String?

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

def set_boot_source(iso_path : String?, disk_paths : Array(String)) : Nil
  @iso_path = iso_path
  @disk_paths = disk_paths.dup
end

def bootstrap_started : Nil
  @bootstrap_status = "running"
  @bootstrap_error = nil
end

def bootstrap_succeeded : Nil
  @bootstrap_status = "succeeded"
  @bootstrap_error = nil
end

def bootstrap_failed(message : String) : Nil
  @bootstrap_status = "failed"
  @bootstrap_error = message
end

def finish(status : String, message : String? = nil) : Bool
  return false if @finished_at

  @status = status
  @error = message
  @finished_at = Time.utc
  true
end

def to_json : String
  JSON.build do |json|
    json.object do
      json.field "schema_version", 1
      json.field "run_id", @run_id
      json.field "host_pid", @host_pid
      json.field "started_at", @started_at.to_s
      json.field "finished_at", @finished_at.try(&.to_s)
      json.field "status", @status
      json.field "bootstrap_status", @bootstrap_status
      json.field "bootstrap_error", @bootstrap_error
      json.field "iso_path", @iso_path
      json.field "disk_paths", @disk_paths
      json.field "error", @error
    end
  end
end
