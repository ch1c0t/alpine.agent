def connected? : Bool
  response = @vm.execute_qmp("query-chardev")
  values = response.as_h["return"]?.try(&.as_a)
  chardevs = values || [] of JSON::Any
  chardevs.any? do |chardev|
    info = chardev.as_h
    label = info["label"]?.try(&.as_s)
    opened = info["frontend-open"]?.try(&.as_bool)
    label == "qga0" && opened == true
  end
end

def wait_until_connected(timeout : Time::Span) : Nil
  deadline = Time.instant + timeout
  last_error = nil.as(String?)
  loop do
    begin
      return if connected?
    rescue error
      last_error = error.message
    end
    if Time.instant >= deadline
      detail = last_error ? ": #{last_error}" : ""
      raise "Timed out waiting for the QEMU Guest Agent#{detail}"
    end
    sleep 250.milliseconds
  end
end
