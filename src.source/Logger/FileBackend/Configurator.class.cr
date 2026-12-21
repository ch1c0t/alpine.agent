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
