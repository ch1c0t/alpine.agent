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
  CONSOLE_BACKEND = Log::IOBackend.new(STDERR, formatter: FORMATTER)
  
  @@file : File? = nil
  @@file_backend : Log::IOBackend? = nil
  
  def self.attach_file(path : String) : Nil
    file = File.open(path, "a", 0o600)
    File.chmod(path, 0o600)
    @@file.try &.close
    @@file = file
    @@file_backend = Log::IOBackend.new(
      file,
      formatter: FORMATTER,
      dispatcher: Log::DispatchMode::Sync
    )
    configure
  end
  
  def self.detach_file : Nil
    @@file_backend = nil
    @@file.try &.close
    @@file = nil
    configure
  end
  
  private def self.configure : Nil
    Log.setup do |config|
      config.bind "*", LOG_LEVEL, CONSOLE_BACKEND
      config.bind "amqp.*", Log::Severity::Warn, CONSOLE_BACKEND
      if backend = @@file_backend
        config.bind "*", LOG_LEVEL, backend
        config.bind "amqp.*", Log::Severity::Warn, backend
      end
    end
  end
  
  configure
  
end
