def command_output(text : String) : String
  lines = text.lines
  prompt_index = lines.rindex do |candidate|
    normalized = normalized_line(candidate)
    normalized.includes?("localhost") && normalized.ends_with?("#")
  end
  return "" unless prompt_index

  command_index = lines[0...prompt_index].rindex do |candidate|
    normalized = normalized_line(candidate)
    is_command = normalized.includes?("localhost")
    is_command &&
      normalized.includes?("#") &&
      !normalized.ends_with?("#")
  end
  return "" unless command_index

  lines[(command_index + 1)...prompt_index].join("\n").strip
end
