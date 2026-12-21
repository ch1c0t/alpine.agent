def state_directory(
  xdg_state_home : String? = ENV["XDG_STATE_HOME"]?,
  home : String = ENV.fetch("HOME", Dir.current)
) : String
  state_home = if xdg_state_home && xdg_state_home.starts_with?("/")
    xdg_state_home
  else
    File.join(home, ".local", "state")
  end
  File.join(state_home, "alpine.agent")
end
