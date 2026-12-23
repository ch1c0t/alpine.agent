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
