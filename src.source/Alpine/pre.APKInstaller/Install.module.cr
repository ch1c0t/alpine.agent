def log_path(name : String) : String
  File.join(@shared_path, "alpine", "packages", name,
    @run.id, "install.log")
end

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
      command = install_command(name, apk)
      @guest_agent.execute_streaming(command, 1800.seconds) do |stream, chunk|
        record(path, stream, chunk, &on_output)
      end
    else
      message = "No cached APK for #{name}; building from " +
        "#{binary.branch}\n"
      record(path, :stdout, message, &on_output)
      @binary_updater.update(binary) do |stream, chunk|
        record(path, stream, chunk, &on_output)
      end
    end
  rescue error
    message = "Guest binary setup failed for #{name}: #{error}"
    record(path, :stderr, "#{message}\n", &on_output)
    raise "#{message}. Shared log: #{path}"
  end
end

private def cached_apk(name, version) : String?
  return unless cache = @package_cache
  key = File.join(cache.host_directory, "#{name}.rsa.pub")
  asset = File.join(cache.host_directory, "#{name}-x86_64.apk")
  return asset if File.file?(asset) && File.file?(key)
  pattern = File.join(cache.host_directory, "#{name}-#{version}-r*.apk")
  apk = Dir.glob(pattern).first?
  apk if apk && File.file?(key)
end
