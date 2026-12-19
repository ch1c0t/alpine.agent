def run : Nil
  Signal::INT.trap { terminate_on_signal }
  Signal::TERM.trap { terminate_on_signal }
  begin
    focus = self.class.focus?
    @definition.start(focus: focus)
    @started = true

    if focus
      Log.info { "Alpine REPL started in session 'alpine'." }
    else
      Log.info { "Alpine REPL started in session 'alpine'; switch to it with: tmux switch-client -t alpine" }
    end

    # Provision asynchronously so DNS, mirror, and package failures never
    # prevent the user from entering or using the host REPL.
    spawn do
      begin
        @agent.bootstrap
      rescue error
        Log.error { "Automatic guest bootstrap failed; the host REPL remains available. Run bootstrap to retry: #{error.message}" }
      end
    end

    @definition.serve
  ensure
    stop
  end
end

def stop : Nil
  return if @stopped
  @stopped = true
  @definition.stop if @started
end

private def terminate_on_signal : Nil
  begin
    stop
  ensure
    @agent.terminate
    exit
  end
end
