def bootstrap_step(command : String, &) : Nil
  @mutex.synchronize do
    @store.append_bootstrap_event("step_started", command)
  end
  begin
    yield
    @mutex.synchronize do
      @store.append_bootstrap_event("step_succeeded", command)
    end
  rescue error
    @mutex.synchronize do
      @store.append_bootstrap_event("step_failed", command, error.message)
    end
    raise error
  end
end
