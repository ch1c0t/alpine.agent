def execute_commands(commands_file : String) : Nil
  source = File.expand_path(commands_file)
  unless File.file?(source)
    raise "Command YAML file does not exist: #{source}"
  end

  relative = File.join("alpine", "cmdd", @run.id)
  directory = File.join(@shared_path, relative)
  Dir.mkdir_p(directory)
  File.copy(source, File.join(directory, "commands.yml"))
  guest_root = File.join("/mnt/shared", relative)
  guest_path = File.join(guest_root, "commands.yml")
  report_path = File.join(guest_root, "runs")

  command = "CMDD_RUNS_DIR='#{report_path}' cmdd '#{guest_path}'"
  @run.bootstrap_step("run cmdd command list") do
    @guest_agent.execute_streaming(
      command, 1800.seconds
    ) do |stream, chunk|
      io = stream == :stderr ? STDERR : STDOUT
      io.print(chunk)
      io.flush
    end
  end
end
