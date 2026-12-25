def prepare_cmdd : Nil
  Alpine::CMDDBuildWindow.new(@run.cmdd_build_log_path).start
  @run.bootstrap_step("install cmdd APK") do
    @apk_installer.install(
      "cmdd", "ch1c0t/cmdd", "0.1.0"
    ) do |stream, chunk|
      @run.record_cmdd_build_output(stream, chunk)
    end
  rescue error
    raise "#{error.message}. Build log: #{@run.cmdd_build_log_path}"
  ensure
    @run.finish_cmdd_build_output
  end
end
