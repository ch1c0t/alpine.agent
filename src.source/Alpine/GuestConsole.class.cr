# Pure guest-console helpers shared by bootstrap and the host REPL.
#
# The agent uses these while QEMU Guest Agent is not yet available. Keeping
# key mapping and OCR interpretation here prevents the REPL from owning boot logic.
FONT_HEIGHTS = [12, 14, 16, 18, 20, 22, 24, 28, 32] of Int32

def self.font_path(height : Int32) : String
  unless FONT_HEIGHTS.includes?(height)
    available = FONT_HEIGHTS.map(&.to_s).join(", ")
    raise ArgumentError.new("Unsupported font height #{height}px. Available heights: #{available}.")
  end
  "/usr/share/consolefonts/ter-1#{height}n.psf.gz"
end

# Map supported characters to QEMU keycodes for the guest's US console layout.
def self.keycodes(character : Char) : Array(String)
  case character
  when 'a'..'z', '0'..'9' then [character.to_s]
  when ' ' then ["spc"]
  when '-' then ["minus"]
  when '_' then ["shift", "minus"]
  when '/' then ["slash"]
  when '.' then ["dot"]
  when '=' then ["equal"]
  else raise ArgumentError.new("Unsupported guest-console character: #{character.inspect}")
  end
end

# Reserve a conservative input budget for one QMP round-trip per character.
def self.input_timeout(command : String) : Time::Span
  command.size.seconds
end

def self.command_error?(text : String) : Bool
  normalized = text.downcase
  [
    "error:", "not found", "no such file or directory", "does not exist",
    "not a mountpoint", "not a mount point", "permission denied",
    "operation not permitted", "failed", "unable to", "can't ", "cannot ",
  ].any? { |message| normalized.includes?(message) }
end

# Ignore the blinking cursor which OCR may append to the prompt.
private def self.normalized_line(line : String) : String
  line.downcase.gsub(/\s+/, "").gsub(/[_█▏▎▌]+$/, "")
end

def self.prompt?(text : String) : Bool
  line = text.lines.reverse_each
    .map { |candidate| normalized_line(candidate) }
    .find { |candidate| !candidate.empty? }
  !!(line && line.includes?("localhost") && line.ends_with?("#"))
end

# Extract only the output belonging to the latest echoed command.
def self.command_output(text : String) : String
  lines = text.lines
  prompt_index = lines.rindex do |candidate|
    normalized = normalized_line(candidate)
    normalized.includes?("localhost") && normalized.ends_with?("#")
  end
  return "" unless prompt_index

  command_index = lines[0...prompt_index].rindex do |candidate|
    normalized = normalized_line(candidate)
    normalized.includes?("localhost") && normalized.includes?("#") && !normalized.ends_with?("#")
  end
  return "" unless command_index

  lines[(command_index + 1)...prompt_index].join("\n").strip
end

def self.command_complete?(text : String) : Bool
  prompt?(text)
end
