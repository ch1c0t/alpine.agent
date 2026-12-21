def keycodes(character : Char) : Array(String)
  case character
  when 'a'..'z', '0'..'9' then [character.to_s]
  when ' ' then ["spc"]
  when '-' then ["minus"]
  when '_' then ["shift", "minus"]
  when '/' then ["slash"]
  when '.' then ["dot"]
  when '=' then ["equal"]
  else
    raise ArgumentError.new(
      "Unsupported guest-console character: #{character.inspect}"
    )
  end
end

def input_timeout(command : String) : Time::Span
  command.size.seconds
end
