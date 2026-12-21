require "log"

module Logger
  class FileBackend
    class Configurator
      def self.configure(file : File?) : Nil
        console = Log::IOBackend.new(STDERR, formatter: FORMATTER)
        file_backend = file.try do |output|
          Log::IOBackend.new(
            output,
            formatter: FORMATTER,
            dispatcher: Log::DispatchMode::Sync
          )
        end
        Log.setup do |config|
          config.bind "*", LOG_LEVEL, console
          config.bind "amqp.*", Log::Severity::Warn, console
          if backend = file_backend
            config.bind "*", LOG_LEVEL, backend
            config.bind "amqp.*", Log::Severity::Warn, backend
          end
        end
      end
    end
  
    @@file : File? = nil
    
    def self.attach(path : String) : Nil
      file = File.open(path, "a", 0o600)
      File.chmod(path, 0o600)
      previous = @@file
      @@file = file
      configure
      previous.try &.close
    end
    
    def self.detach : Nil
      previous = @@file
      @@file = nil
      configure
      previous.try &.close
    end
    
    def self.configure : Nil
      Configurator.configure(@@file)
    end
  end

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
  
  def self.attach_file(path : String) : Nil
    FileBackend.attach(path)
  end
  
  def self.detach_file : Nil
    FileBackend.detach
  end
  
  FileBackend.configure
end