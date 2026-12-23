module SpecSupport
  class StagingGuest < GuestAgent
    def initialize(@stage_path : String, events)
      super(events)
    end

    def execute_streaming(command : String,
      timeout : Time::Span = 30.seconds,
      &on_output : Symbol, String ->) : Nil
      File.write(@stage_path, "fake ISO") if command.includes?("cp -f")
      super(command, timeout) do |stream, chunk|
        yield stream, chunk
      end
    end
  end
end
