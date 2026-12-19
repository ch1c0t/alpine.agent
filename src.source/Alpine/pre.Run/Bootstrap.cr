def bootstrap_started : Nil
  @mutex.synchronize do
    @metadata.bootstrap_started
    @store.write_metadata(@metadata)
    @store.append_bootstrap_event("started")
  end
end

# Own the complete lifecycle of one bootstrap command, including failure events.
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

def bootstrap_succeeded : Nil
  @mutex.synchronize do
    @metadata.bootstrap_succeeded
    @store.write_metadata(@metadata)
    @store.append_bootstrap_event("succeeded")
  end
end

def bootstrap_failed(message : String) : Nil
  @mutex.synchronize do
    @metadata.bootstrap_failed(message)
    @store.write_metadata(@metadata)
    @store.append_bootstrap_event("failed", nil, message)
  end
end
