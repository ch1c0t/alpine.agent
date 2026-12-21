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
