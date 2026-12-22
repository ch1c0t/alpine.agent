private def bootstrap_in_background : Nil
  spawn do
    begin
      if @agent.bootstrap && @install_cmdd
        @agent.install_cmdd
        if commands_file = @commands_file
          @agent.run_cmdd(commands_file)
        end
      end
    rescue error
      Log.error do
        message = if @install_cmdd
          "Automatic cmdd setup failed; host REPL remains available: "
        else
          "Automatic guest bootstrap failed; host REPL remains "
        end
        message += error.message || error.to_s
        message
      end
    end
  end
end
