private def run_git(
  arguments : Array(String),
  &on_output : String ->
) : Nil
  yield("$ git #{arguments.join(" ")}\n")
  output = IO::Memory.new
  status = Process.run(
    "git", arguments, output: output, error: output
  )
  result = output.to_s
  yield(result) unless result.empty?
  raise "git command failed: #{arguments.join(" ")}" unless
    status.success?
end
