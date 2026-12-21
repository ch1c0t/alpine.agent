include Step

def bootstrap_started : Nil
  @mutex.synchronize do
    @metadata.bootstrap_started
    @store.write_metadata(@metadata)
    @store.append_bootstrap_event("started")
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
