require "log"

module Logger
  @@process_name = PROGRAM_NAME.split('/').last

  @@log_level = case ENV.fetch("XEPHYR_LOG_LEVEL", "INFO").upcase
                when "TRACE" then Log::Severity::Trace
                when "DEBUG" then Log::Severity::Debug
                when "INFO"  then Log::Severity::Info
                when "WARN"  then Log::Severity::Warn
                when "ERROR" then Log::Severity::Error
                when "FATAL" then Log::Severity::Fatal
                else
                  STDERR.puts "Invalid XEPHYR_LOG_LEVEL; using INFO"
                  Log::Severity::Info
                end

  @@formatter = Log::Formatter.new do |entry, io|
    io << "[" << @@process_name << "] "
    Log::ShortFormat.format(entry, io)
  end
  @@console_backend = Log::IOBackend.new(STDERR, formatter: @@formatter)
  @@log_file : File? = nil
  @@file_backend : Log::IOBackend? = nil

  # Add a synchronous file sink without changing the console log format.
  def self.attach_file(path : String) : Nil
    previous_file = @@log_file
    file = File.open(path, "a", 0o600)
    File.chmod(path, 0o600)
    @@log_file = file
    @@file_backend = Log::IOBackend.new(
      file,
      formatter: @@formatter,
      dispatcher: Log::DispatchMode::Sync
    )
    configure
    previous_file.try &.close
  end

  # Restore console-only logging. Useful when a run has finished and in specs.
  def self.detach_file : Nil
    previous_file = @@log_file
    @@log_file = nil
    @@file_backend = nil
    configure
    previous_file.try &.close
  end

  private def self.configure : Nil
    Log.setup do |config|
      config.bind "*", @@log_level, @@console_backend
      config.bind "amqp.*", Log::Severity::Warn, @@console_backend

      if backend = @@file_backend
        config.bind "*", @@log_level, backend
        config.bind "amqp.*", Log::Severity::Warn, backend
      end
    end
  end

  configure
end
