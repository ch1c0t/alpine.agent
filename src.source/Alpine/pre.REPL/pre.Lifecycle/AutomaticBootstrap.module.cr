private def bootstrap_in_background : Nil
  spawn do
    begin
      @agent.bootstrap
    rescue error
      Log.error do
        message = "Automatic guest bootstrap failed; host REPL remains "
        message += "available. Run bootstrap to retry: "
        message += error.message || error.to_s
        message
      end
    end
  end
end
