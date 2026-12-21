def record_cmdd_build_output(stream : Symbol, chunk : String) : Nil
  return if chunk.empty?
  @mutex.synchronize { append_complete_lines(stream, chunk) }
end

def finish_cmdd_build_output : Nil
  @mutex.synchronize do
    output = String.build do |text|
      @cmdd_build_buffers.each do |stream, line|
        next if line.empty?
        text << "[#{stream}] " << line << '\n'
      end
    end
    @store.append_cmdd_build_output(output) unless output.empty?
    @cmdd_build_buffers.clear
  end
end

private def append_complete_lines(stream : Symbol, chunk : String)
  buffer = (@cmdd_build_buffers[stream]? || "") + chunk
  lines = buffer.split('\n', remove_empty: false)
  remainder = if buffer.ends_with?("\n")
    lines.pop
    ""
  else
    lines.pop? || ""
  end
  @cmdd_build_buffers[stream] = remainder
  output = String.build do |text|
    lines.each do |line|
      text << "[#{stream}] " << line << '\n'
    end
  end
  @store.append_cmdd_build_output(output) unless output.empty?
end
