def run : Nil
  Signal::INT.trap { stop; exit }
  Signal::TERM.trap { stop; exit }
  focus = ENV.fetch(FOCUS_ENV, "true").downcase != "false"
  begin
    @definition.start(focus: focus)
    @started = true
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
