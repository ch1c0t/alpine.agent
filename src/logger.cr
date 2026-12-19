require "log"

module Logger
  PROCESS_NAME = PROGRAM_NAME.split('/').last
  
  LOG_LEVEL = case ENV.fetch("XEPHYR_LOG_LEVEL", "INFO").upcase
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
  
  FORMATTER = Log::Formatter.new do |entry, io|
    io << "[" << PROCESS_NAME << "] "
    Log::ShortFormat.format(entry, io)
  end
  
  @@file : File? = nil
  
  def self.attach_file(path : String) : Nil
    file = File.open(path, "a", 0o600)
    File.chmod(path, 0o600)
    previous_file = @@file
    @@file = file
    configure
    previous_file.try &.close
  end
  
  def self.detach_file : Nil
    previous_file = @@file
    @@file = nil
    configure
    previous_file.try &.close
  end
  
  private def self.configure : Nil
    # Log.setup closes the previous builder's backends, so never reuse them.
    console_backend = Log::IOBackend.new(STDERR, formatter: FORMATTER)
    file_backend = @@file.try do |file|
      Log::IOBackend.new(
        file,
        formatter: FORMATTER,
        dispatcher: Log::DispatchMode::Sync
      )
    end
  
    Log.setup do |config|
      config.bind "*", LOG_LEVEL, console_backend
      config.bind "amqp.*", Log::Severity::Warn, console_backend
      if backend = file_backend
        config.bind "*", LOG_LEVEL, backend
        config.bind "amqp.*", Log::Severity::Warn, backend
      end
    end
  end
  
  configure
  
end
