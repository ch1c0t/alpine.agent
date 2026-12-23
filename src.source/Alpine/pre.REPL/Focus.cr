def focus? : Bool
  value = ENV.fetch(FOCUS_ENV, "true").strip.downcase
  case value
  when "1", "true", "yes", "on"
    true
  when "0", "false", "no", "off"
    false
  else
    message = "#{FOCUS_ENV} must be a boolean "
    message += "(true/false, yes/no, on/off, or 1/0)"
    raise ArgumentError.new("#{message}; got #{value.inspect}")
  end
end

def focus_for(mkiso : Bool) : Bool
  return ENV["TMUX"]?.nil? if mkiso
  focus?
end
