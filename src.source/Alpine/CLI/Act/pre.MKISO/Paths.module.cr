private def resolve_paths(agent) : Tuple(String, String)
  path = @arguments.first?
  if path && config_argument?(path)
    config = File.expand_path(path)
    settings = Alpine::MKISOConfig.read(config)
    {config, settings.host_output_path}
  else
    config = File.join(agent.run.directory, "mkiso-default.yml")
    File.write(config, Alpine::DEFAULT_MKISO_CONFIG)
    settings = Alpine::MKISOConfig.read(config)
    {config, settings.host_output_path(path)}
  end
end

private def config_argument?(path : String) : Bool
  extension = File.extname(path).downcase
  return true if %w(.yml .yaml).includes?(extension)
  !extension.eq(".iso") && File.file?(path)
end
