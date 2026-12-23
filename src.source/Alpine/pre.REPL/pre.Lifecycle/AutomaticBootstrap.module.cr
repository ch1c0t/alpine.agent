private def bootstrap_in_background : Nil
  spawn do
    begin
      if @install_cmdd
        if @agent.bootstrap_cmdd
          if commands_file = @commands_file
            @agent.run_cmdd(commands_file)
          end
        end
      elsif request = @mkiso_request
        run_mkiso(request)
      else
        @agent.bootstrap
      end
    rescue error
      Log.error do
        message = setup_error_prefix
        message += error.message || error.to_s
        message
      end
    end
  end
end

private def setup_error_prefix : String
  return "Automatic cmdd setup failed; host REPL remains available: " if
    @install_cmdd
  return "Automatic mkiso failed; host REPL remains available: " if
    @mkiso_request
  "Automatic guest bootstrap failed; host REPL remains available: "
end
