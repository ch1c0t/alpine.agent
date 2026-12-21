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
