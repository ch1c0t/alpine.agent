private def write_output(log, stream, chunk)
  log << "[#{stream}] " << chunk
  log.flush
end
