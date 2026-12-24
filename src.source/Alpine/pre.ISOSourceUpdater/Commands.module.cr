
private def run_command(
  name : String,
  arguments : Array(String),
  chdir : String?,
  &on_output : String ->
) : Nil
  output = IO::Memory.new
  status = Process.run(
    name, arguments, chdir: chdir,
    output: output, error: output
  )
  result = output.to_s
  yield(result) unless result.empty?
  unless status.success?
    message = "#{name} failed with exit code #{status.exit_code}"
    raise "#{message}: #{result}" unless result.empty?
    raise message
  end
end
