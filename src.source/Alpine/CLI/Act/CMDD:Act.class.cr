def validate_arguments
  if @arguments.size > 1
    STDERR.puts "Usage: alpine.agent cmdd [PATH_TO_YAML_FILE]"
    exit 1
  end
  if path = @arguments.first?
    unless File.file?(path)
      STDERR.puts "YAML file not found: #{path}"
      exit 1
    end
  end
end

protected def perform(agent : Alpine::Agent) : Nil
  Log.info { "Alpine agent is running. Starting cmdd REPL." }
  Alpine::REPL.new(agent, true, @arguments.first?).run
end
