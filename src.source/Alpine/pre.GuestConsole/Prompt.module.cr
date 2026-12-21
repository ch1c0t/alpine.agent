private def normalized_line(line : String) : String
  line.downcase.gsub(/\s+/, "").gsub(/[_█▏▎▌]+$/, "")
end

def prompt?(text : String) : Bool
  line = text.lines.reverse_each
    .map { |candidate| normalized_line(candidate) }
    .find { |candidate| !candidate.empty? }
  !!(line && line.includes?("localhost") && line.ends_with?("#"))
end

def command_complete?(text : String) : Bool
  prompt?(text)
end
