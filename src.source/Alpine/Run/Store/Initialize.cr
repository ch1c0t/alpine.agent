def initialize(state_directory : String)
  base = File.expand_path(state_directory)
  runs = File.join(base, "runs")
  [base, runs].each do |path|
    Dir.mkdir_p(path, 0o700)
    File.chmod(path, 0o700)
  end
  @id = create_run_directory(runs)
  @directory = File.join(runs, @id)
  @metadata_path = File.join(@directory, "run.json")
  @bootstrap_log_path = File.join(@directory, "bootstrap.jsonl")
  @agent_log_path = File.join(@directory, "agent.log")
  File.write(@agent_log_path, "")
  File.chmod(@agent_log_path, 0o600)
  @guest_console_directory = File.join(@directory, "guest-console")
  Dir.mkdir(@guest_console_directory, 0o700)
  @ocr_log_path = File.join(@guest_console_directory, "ocr.log")
  update_latest(base)
end
