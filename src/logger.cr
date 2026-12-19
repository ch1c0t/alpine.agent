require "log"

module Logger
  process_name = PROGRAM_NAME.split('/').last
  
  log_level = case ENV.fetch("XEPHYR_LOG_LEVEL", "INFO").upcase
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
  
  formatter = Log::Formatter.new do |entry, io|
    io << "[" << process_name << "] "
    Log::ShortFormat.format(entry, io)
  end
  console_backend = Log::IOBackend.new(STDERR, formatter: formatter)
  @@file : File? = nil
  @@file_backend : Log::IOBackend? = nil
  @@console_backend = console_backend
  @@log_level = log_level
  @@formatter = formatter
  
  def self.attach_file(path : String) : Nil
    file = File.open(path, "a", 0o600)
    File.chmod(path, 0o600)
    @@file.try &.close
    @@file = file
    @@file_backend = Log::IOBackend.new(
      file,
      formatter: @@formatter,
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
