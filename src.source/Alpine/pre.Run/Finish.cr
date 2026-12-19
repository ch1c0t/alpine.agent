def finish(status : String = "completed", message : String? = nil) : Nil
  @mutex.synchronize do
    if @metadata.finish(status, message)
      @store.write_metadata(@metadata)
    end
  end
end
