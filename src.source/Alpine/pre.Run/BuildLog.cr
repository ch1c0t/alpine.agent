def record_cmdd_build_output(stream : Symbol, chunk : String) : Nil
  return if chunk.empty?
  @mutex.synchronize do
    @store.append_cmdd_build_output(stream, chunk)
  end
end
