module SpecSupport
  module GuestAgentStreaming
    def execute_streaming(
      command : String,
      timeout : Time::Span = 30.seconds,
      &on_output : Symbol, String ->
    ) : Nil
      stage = @stage_path
      if stage && command.includes?("cp -f")
        File.write(stage, "fake ISO")
      end
      @events << "qga.execute_streaming:#{command}"
      return if command.starts_with?("cmdd ")
      yield :stdout, "cmdd build "
      yield :stdout, "output\npartial"
      yield :stderr, "cmdd build diag"
      yield :stderr, "nostics\n"
      if command.includes?("AGENT_APK_READY")
        yield :stdout, "AGENT_APK_READY\n"
      end
      raise @streaming_error.not_nil! if @streaming_error
    end
  end
end
