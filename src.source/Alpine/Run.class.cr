# One directory per invocation. The shared APK cache deliberately lives elsewhere.
class Run
  getter id : String
  getter directory : String
  getter metadata_path : String
  getter bootstrap_log_path : String
  getter guest_console_directory : String
  getter ocr_log_path : String

  @state_directory : String
  @runs_directory : String
  @started_at : Time
  @finished_at : Time?
  @status : String
  @bootstrap_status : String
  @bootstrap_error : String?
  @iso_path : String?
  @disk_paths : Array(String)
  @error : String?
  @mutex : Mutex

  def self.state_directory(xdg_state_home : String? = ENV["XDG_STATE_HOME"]?, home : String = ENV.fetch("HOME", Dir.current)) : String
    state_home = if xdg_state_home && xdg_state_home.starts_with?("/")
      xdg_state_home
    else
      File.join(home, ".local", "state")
    end

    File.join(state_home, "alpine.agent")
  end

  def initialize(state_directory : String? = nil)
    @state_directory = File.expand_path(state_directory || self.class.state_directory)
    @runs_directory = File.join(@state_directory, "runs")
    Dir.mkdir_p(@state_directory, 0o700)
    File.chmod(@state_directory, 0o700)
    Dir.mkdir_p(@runs_directory, 0o700)
    File.chmod(@runs_directory, 0o700)

    @started_at = Time.utc
    base_id = "#{@started_at.to_s("%Y%m%dT%H%M%S")}-#{Process.pid}"
    candidate = base_id
    suffix = 0
    loop do
      candidate_directory = File.join(@runs_directory, candidate)
      unless Dir.exists?(candidate_directory)
        Dir.mkdir(candidate_directory, 0o700)
        break
      end
      suffix += 1
      candidate = "#{base_id}-#{suffix}"
    end

    @id = candidate
    @directory = File.join(@runs_directory, @id)
    @metadata_path = File.join(@directory, "run.json")
    @bootstrap_log_path = File.join(@directory, "bootstrap.jsonl")
    @guest_console_directory = File.join(@directory, "guest-console")
    Dir.mkdir(@guest_console_directory, 0o700)
    @ocr_log_path = File.join(@guest_console_directory, "ocr.log")

    @finished_at = nil
    @status = "running"
    @bootstrap_status = "pending"
    @bootstrap_error = nil
    @iso_path = nil
    @disk_paths = [] of String
    @error = nil
    @mutex = Mutex.new

    write_metadata
    update_latest
  end

  def set_boot_source(iso_path : String?, disk_paths : Array(String)) : Nil
    @mutex.synchronize do
      @iso_path = iso_path
      @disk_paths = disk_paths
      write_metadata
    end
  end

  def bootstrap_started : Nil
    @mutex.synchronize do
      @bootstrap_status = "running"
      @bootstrap_error = nil
      write_metadata
      append_bootstrap_event("started")
    end
  end

  def record_bootstrap_step(command : String, status : String, message : String? = nil) : Nil
    unless ["started", "succeeded", "failed"].includes?(status)
      raise ArgumentError.new("Invalid bootstrap step status: #{status.inspect}")
    end

    @mutex.synchronize do
      append_bootstrap_event("step_#{status}", command, message)
    end
  end

  def bootstrap_succeeded : Nil
    @mutex.synchronize do
      @bootstrap_status = "succeeded"
      @bootstrap_error = nil
      write_metadata
      append_bootstrap_event("succeeded")
    end
  end

  def bootstrap_failed(message : String) : Nil
    @mutex.synchronize do
      @bootstrap_status = "failed"
      @bootstrap_error = message
      write_metadata
      append_bootstrap_event("failed", nil, message)
    end
  end

  def record_guest_console_ocr(command : String, text : String) : Nil
    @mutex.synchronize do
      File.open(@ocr_log_path, "a") do |file|
        file.puts("[#{timestamp}] #{command}")
        file.puts(text)
        file.puts
      end
    end
  end

  def finish(status : String = "completed", message : String? = nil) : Nil
    @mutex.synchronize do
      unless @finished_at
        @status = status
        @error = message
        @finished_at = Time.utc
        write_metadata
      end
    end
  end

  private def timestamp : String
    Time.utc.to_s("%Y-%m-%dT%H:%M:%SZ")
  end

  private def append_bootstrap_event(event : String, command : String? = nil, message : String? = nil) : Nil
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

  private def write_metadata : Nil
    contents = JSON.build do |json|
      json.object do
        json.field "schema_version", 1
        json.field "run_id", @id
        json.field "host_pid", Process.pid
        json.field "started_at", @started_at.to_s
        json.field "finished_at", @finished_at.try(&.to_s)
        json.field "status", @status
        json.field "bootstrap_status", @bootstrap_status
        json.field "bootstrap_error", @bootstrap_error
        json.field "iso_path", @iso_path
        json.field "disk_paths", @disk_paths
        json.field "error", @error
      end
    end

    File.write(@metadata_path, contents + "\n")
  end

  private def update_latest : Nil
    temporary_path = File.join(@state_directory, ".latest-#{@id}")
    File.symlink(File.join("runs", @id), temporary_path)
    File.rename(temporary_path, File.join(@state_directory, "latest"))
  end
end
