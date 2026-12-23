private def resolve_paths(agent) : Tuple(String, String)
  path = @arguments.first?
  if path && config_argument?(path)
    config = expand_argument_path(path)
    settings = Alpine::MKISOConfig.read(config)
    destination = settings.host_output_path(nil, agent.vm.shared_path)
    {config, destination}
  else
    config = File.join(agent.run.directory, "mkiso-default.yml")
    File.write(config, Alpine::MKISOConfig::DEFAULT_CONFIG)
    settings = Alpine::MKISOConfig.read(config)
    {config, settings.host_output_path(path)}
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
