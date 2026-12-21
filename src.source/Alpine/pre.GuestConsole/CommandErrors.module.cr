def command_error?(text : String) : Bool
  messages = [
    "error:", "not found", "no such file or directory",
    "does not exist", "not a mountpoint", "not a mount point",
    "permission denied", "operation not permitted", "failed",
    "unable to", "can't ", "cannot ",
  ]
  normalized = text.downcase
  messages.any? { |message| normalized.includes?(message) }
end
