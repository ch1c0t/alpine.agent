include ConfigPath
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
  config, destination = resolve_paths(agent)
  Log.info { "Alpine agent is running. Starting mkiso REPL." }
  request = Alpine::MKISORequest.new(config, destination)
  Alpine::REPL.new(agent, mkiso_request: request).run
end
