include Paths

def validate_arguments
  if @arguments.size > 1
    STDERR.puts "Usage: alpine.agent mkiso [PATH]"
    exit 1
  end
  if path = @arguments.first?
    expanded = expand_argument_path(path)
    if config_argument?(expanded) && !File.file?(expanded)
      STDERR.puts "YAML config not found: #{expanded}"
      exit 1
    end
  end
end

protected def perform(agent : Alpine::Agent) : Nil
  config_path, destination = resolve_paths(agent)
  puts "Preparing Alpine guest..."
  unless agent.guest_provisioned? || agent.bootstrap
    raise "Alpine guest provisioning did not complete"
  end
  agent.mkiso(config_path, destination) { |status| puts status }
end
