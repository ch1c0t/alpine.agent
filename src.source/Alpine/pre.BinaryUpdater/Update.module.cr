def update(
  binary : Alpine::Binary,
  source_path : String? = nil,
  &on_output : Symbol, String ->
) : String
  source = BinarySourceUpdater.new(binary, @shared_path, source_path)
  revision = source.update do |chunk|
    on_output.call(:stdout, chunk)
  end
  build = staged_binary(binary, revision)
  builder = BinaryBuilder.new(build, @package_cache)
  @guest_agent.execute_streaming(
    builder.command, 1800.seconds, &on_output
  )
  revision
end
