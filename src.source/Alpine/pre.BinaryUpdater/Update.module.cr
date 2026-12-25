def update(
  binary : Alpine::Binary,
  source_path : String? = nil,
  version : String = "0.1.0",
  &on_output : Symbol, String ->
) : String
  key = @signing_key || raise "Agent signing key is not configured"
  writer = @file_writer || raise "Guest file transfer is not configured"
  source = BinarySourceUpdater.new(binary, @shared_path, source_path)
  revision = source.update { |chunk| on_output.call(:stdout, chunk) }
  build = staged_binary(binary, revision)
  builder = BinaryBuilder.new(build, @package_cache,
    key.fingerprint, version)
  begin
    prepare_signing_area
    writer.write(Alpine::BinaryUpdater::PUBLIC_KEY_PATH, key.public_key)
    @guest_agent.execute(
      "chmod 644 '#{Alpine::BinaryUpdater::PUBLIC_KEY_PATH}'"
    )
    ready = false
    cached = false
    @guest_agent.execute_streaming(
      builder.command, 1800.seconds
    ) do |stream, chunk|
      ready ||= chunk.includes?("AGENT_APK_READY")
      cached ||= chunk.includes?("AGENT_APK_CACHE_HIT")
      on_output.call(stream, chunk)
    end
    finalize_package(builder, ready, cached, writer, key, &on_output)
  ensure
    cleanup_signing_area
  end
  revision
end
