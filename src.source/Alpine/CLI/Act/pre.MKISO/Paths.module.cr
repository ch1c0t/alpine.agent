private def resolve_paths(agent) : Tuple(String, String)
  path = @arguments.first?
  config, shared = config_path(agent, path)
  resolved = File.join(agent.run.directory, "mkiso-resolved.yml")
  config = Alpine::MKISOConfig.resolve_filename(
    config, resolved, agent.run.id
  )
  settings = Alpine::MKISOConfig.read(config)
  destination = if shared
    settings.host_output_path(nil, agent.vm.shared_path)
  else
    settings.host_output_path(path)
  end
  {config, destination}
end

private def config_path(agent, path) : Tuple(String, Bool)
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
