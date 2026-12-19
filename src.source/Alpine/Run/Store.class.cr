getter id : String
getter directory : String
getter metadata_path : String
getter bootstrap_log_path : String
getter agent_log_path : String
getter guest_console_directory : String
getter ocr_log_path : String

def self.state_directory(xdg_state_home : String? = ENV["XDG_STATE_HOME"]?, home : String = ENV.fetch("HOME", Dir.current)) : String
  state_home = if xdg_state_home && xdg_state_home.starts_with?("/")
    xdg_state_home
  else
    File.join(home, ".local", "state")
  end

  File.join(state_home, "alpine.agent")
end

def initialize(state_directory : String)
  state_directory = File.expand_path(state_directory)
  runs_directory = File.join(state_directory, "runs")

  Dir.mkdir_p(state_directory, 0o700)
  File.chmod(state_directory, 0o700)
  Dir.mkdir_p(runs_directory, 0o700)
  File.chmod(runs_directory, 0o700)

  @id = create_run_directory(runs_directory)
  @directory = File.join(runs_directory, @id)
  @metadata_path = File.join(@directory, "run.json")
  @bootstrap_log_path = File.join(@directory, "bootstrap.jsonl")
  @agent_log_path = File.join(@directory, "agent.log")
  File.write(@agent_log_path, "")
  File.chmod(@agent_log_path, 0o600)
  @guest_console_directory = File.join(@directory, "guest-console")
  Dir.mkdir(@guest_console_directory, 0o700)
  @ocr_log_path = File.join(@guest_console_directory, "ocr.log")

  update_latest(state_directory)
end

def write_metadata(metadata : Metadata) : Nil
  File.write(@metadata_path, metadata.to_json + "\n")
end

def append_bootstrap_event(event : String, command : String? = nil, message : String? = nil) : Nil
  line = JSON.build do |json|
    json.object do
      json.field "timestamp", timestamp
      json.field "event", event
      json.field "command", command
      json.field "message", message
    end
  end

  File.open(@bootstrap_log_path, "a") do |file|
    file.puts(line)
  end
end

def append_guest_console_ocr(command : String, text : String) : Nil
  File.open(@ocr_log_path, "a") do |file|
    file.puts("[#{timestamp}] #{command}")
    file.puts(text)
    file.puts
  end
end

private def create_run_directory(runs_directory : String) : String
  timestamp = Time.utc.to_s("%Y%m%dT%H%M%S")
  prefix = "#{timestamp}-#{Process.pid}"
  suffix = 0

  loop do
    id = suffix == 0 ? prefix : "#{prefix}-#{suffix}"
    directory = File.join(runs_directory, id)
    unless Dir.exists?(directory)
      Dir.mkdir(directory, 0o700)
      return id
    end
    suffix += 1
  end
end

private def update_latest(state_directory : String) : Nil
  temporary_path = File.join(state_directory, ".latest-#{@id}")
  File.symlink(File.join("runs", @id), temporary_path)
  File.rename(temporary_path, File.join(state_directory, "latest"))
end

private def timestamp : String
  Time.utc.to_s("%Y-%m-%dT%H:%M:%SZ")
end
