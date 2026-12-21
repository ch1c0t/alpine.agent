def finish(status : String, message : String? = nil) : Bool
  return false if @finished_at
  @status = status
  @error = message
  @finished_at = Time.utc
  true
end
