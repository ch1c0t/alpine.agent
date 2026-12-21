def append_cmdd_build_output(output : String) : Nil
  File.open(@cmdd_build_log_path, "a") { |file| file << output }
end
