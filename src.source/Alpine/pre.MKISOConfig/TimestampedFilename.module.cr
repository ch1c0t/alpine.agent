private def timestamped_filename(run_id : String, now : Time) : String
  suffix = run_id.split("-", 2)[1]?
  raise ArgumentError.new("Invalid run ID: #{run_id}") unless suffix
  timestamp = now.to_utc.to_s("%Y%m%dT%H%M%SZ")
  "alpine-#{timestamp}-#{suffix}.iso"
end
