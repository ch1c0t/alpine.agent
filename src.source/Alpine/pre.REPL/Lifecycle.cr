include Session
include AutomaticBootstrap
include Shutdown

def run : Nil
  Signal::INT.trap { terminate_on_signal }
  Signal::TERM.trap { terminate_on_signal }
  begin
    focus = self.class.focus?
    @definition.start(focus: focus)
    @started = true
    log_session(focus)
    bootstrap_in_background
    @definition.serve
  ensure
    stop
  end
end
