module SpecSupport
  class GuestAgent < Alpine::Agent::Bootstrap::GuestAgent
    @events : Array(String)
    @connected : Bool
    @streaming_error : String?
    def initialize(
      @events : Array(String),
      @connected = false,
      @streaming_error : String? = nil,
      @stage_path : String? = nil
    )
    end
    def connected? : Bool
      @events << "qga.connected?"
      @connected
    end
    def wait_until_connected(timeout : Time::Span) : Nil
      @events << "qga.wait"
      @connected = true
    end
    def execute(command : String, timeout : Time::Span = 30.seconds) : Nil
      @events << "qga.execute:#{command}"
    end
    def execute_streaming(command : String,
      timeout : Time::Span = 30.seconds,
      &on_output : Symbol, String ->) : Nil
      stage = @stage_path
      File.write(stage, "fake ISO") if stage && command.includes?("cp -f")
      @events << "qga.execute_streaming:#{command}"
      return if command.starts_with?("cmdd ")
      yield :stdout, "cmdd build "
      yield :stdout, "output\npartial"
      yield :stderr, "cmdd build diag"
      yield :stderr, "nostics\n"
      raise @streaming_error.not_nil! if @streaming_error
    end
  end
end
