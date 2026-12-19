# Detect command failures in console output before treating a returned prompt
# as successful completion. This prevents later bootstrap steps from running
# after a failed module load, mount, or APK operation.
def guest_console_command_error?(text : String) : Bool
  normalized = text.downcase
  [
    "error:",
    "not found",
    "no such file or directory",
    "does not exist",
    "not a mountpoint",
    "not a mount point",
    "permission denied",
    "operation not permitted",
    "failed",
    "unable to",
    "can't ",
    "cannot ",
  ].any? { |message| normalized.includes?(message) }
end

# Normalize OCR text from one console line. The blinking cursor may be
# reported as an underscore (or a block) on the same or following line.
private def normalized_guest_console_line(line : String) : String
  line.downcase.gsub(/\s+/, "").gsub(/[_█▏▎▌]+$/, "")
end

# Recognize the live Alpine root prompt. OCR may misread the tilde in "~#".
def guest_console_prompt?(text : String) : Bool
  line = text.lines.reverse_each
    .map { |candidate| normalized_guest_console_line(candidate) }
    .find { |candidate| !candidate.empty? }

  !!(line && line.includes?("localhost") && line.ends_with?("#"))
end

# Return only the output belonging to the latest command. The console keeps
# previous commands and errors visible, so scanning the whole OCR region can
# mistake an old "not found" message for a failure of the current command.
def guest_console_command_output(text : String) : String
  lines = text.lines
  prompt_index = lines.rindex do |candidate|
    normalized = normalized_guest_console_line(candidate)
    normalized.includes?("localhost") && normalized.ends_with?("#")
  end
  return "" unless prompt_index

  command_index = lines[0...prompt_index].rindex do |candidate|
    normalized = normalized_guest_console_line(candidate)
    normalized.includes?("localhost") &&
      normalized.includes?("#") &&
      !normalized.ends_with?("#")
  end
  return "" unless command_index

  lines[(command_index + 1)...prompt_index].join("\n").strip
end

# Command completion means that the shell prompt has returned. Errors are
# inspected separately, restricted to the output after the latest command.
def guest_console_command_complete?(text : String) : Bool
  guest_console_prompt?(text)
end
