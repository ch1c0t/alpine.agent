def install(
  name : String,
  binary : Binary,
  version : String,
  &on_output : Symbol, String ->
) : Nil
  path = log_path(name)
  begin
    Dir.mkdir_p(File.dirname(path))
    File.write(path, "")
    File.chmod(path, 0o600)
    if apk = cached_apk(name, version)
      install_cached(name, apk, path, &on_output)
    else
      build_from_source(binary, path, &on_output)
    end
  rescue error
    message = "Guest binary setup failed for #{name}: #{error}"
    record(path, :stderr, "#{message}\n", &on_output)
    raise "#{message}. Shared log: #{path}"
  end
end

private def build_from_source(
  binary : Binary,
  path : String,
  &on_output : Symbol, String ->
) : Nil
  message = "No cached APK for #{binary.name}; building from "
  record(path, :stdout, message + "#{binary.branch}\n", &on_output)
  @binary_updater.update(binary) do |stream, chunk|
    record(path, stream, chunk, &on_output)
  end
end

private def install_cached(
  name : String,
  apk : String,
  path : String,
  &on_output : Symbol, String ->
) : Nil
  command = install_command(name, apk)
  @guest_agent.execute_streaming(command, 1800.seconds) do |stream, chunk|
    record(path, stream, chunk, &on_output)
  end
end
