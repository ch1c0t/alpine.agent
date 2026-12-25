private def record(
  path : String,
  stream : Symbol,
  chunk : String,
  &on_output : Symbol, String ->
) : Nil
  File.open(path, "a") do |file|
    file << "[#{stream}] " << chunk
    file.flush
  end
  on_output.call(stream, chunk)
end
