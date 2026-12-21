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
