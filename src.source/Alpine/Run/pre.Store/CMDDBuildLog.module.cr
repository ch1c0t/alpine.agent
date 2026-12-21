def append_cmdd_build_output(stream : Symbol, chunk : String) : Nil
  File.open(@cmdd_build_log_path, "a") do |file|
    file << "[#{stream}] "
    file << chunk
  end
end
