def prepare_cmdd : Nil
  @run.bootstrap_step("prepare static cmdd") do
    Alpine::CMDDBuildWindow.new(@run.cmdd_build_log_path).start
    begin
      @guest_agent.execute_streaming(
        cmdd_command, 1800.seconds
      ) do |stream, chunk|
        @run.record_cmdd_build_output(stream, chunk)
      end
    rescue error
      raise "#{error.message}. Build log: #{@run.cmdd_build_log_path}"
    ensure
      @run.finish_cmdd_build_output
    end
  end
end
