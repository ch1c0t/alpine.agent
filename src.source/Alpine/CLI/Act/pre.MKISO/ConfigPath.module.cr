private def config_path(
  agent, path
) : Tuple(String, Bool)
  if path && config_argument?(path)
    {expand_argument_path(path), true}
  else
    config = File.join(agent.run.directory, "mkiso-default.yml")
    File.write(config, Alpine::MKISOConfig::DEFAULT_CONFIG)
    {config, false}
  end
end

private def config_argument?(path : String) : Bool
  extension = File.extname(path).downcase
  return true if %w(.yml .yaml).includes?(extension)
  extension != ".iso" && File.file?(path)
end

private def expand_argument_path(path : String) : String
  home = ENV.fetch("HOME", Dir.current)
  return home if path == "~"
  return File.expand_path(File.join(home, path[2..])) if
    path.starts_with?("~/")
  File.expand_path(path)
end
