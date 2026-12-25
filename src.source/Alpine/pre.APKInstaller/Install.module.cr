def log_path(name : String) : String
  File.join(@shared_path, "alpine", "packages", name,
    @run.id, "install.log")
end

def install(
  name : String,
  repo : String,
  version : String,
  &on_output : Symbol, String ->
) : Nil
  path = log_path(name)
  begin
    Dir.mkdir_p(File.dirname(path))
    File.write(path, "")
    File.chmod(path, 0o600)
    command = install_command(name, repo, version)
    @guest_agent.execute_streaming(
      command, 1800.seconds
    ) do |stream, chunk|
      record(path, stream, chunk, &on_output)
    end
  rescue error
    message = "APK installation failed for #{name}: #{error}"
    record(path, :stderr, "#{message}\n", &on_output)
    raise "#{message}. Shared log: #{path}"
  end
end
