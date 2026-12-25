def install(
  name : String,
  binary : Binary,
  version : String,
  refresh_source : Bool = false,
  &on_output : Symbol, String -> 
) : Nil
  path = log_path(name)
  begin
    Dir.mkdir_p(File.dirname(path))
    File.write(path, "")
    File.chmod(path, 0o600)
    build_agent_apk(binary, version, path, refresh_source, &on_output)
  rescue error
    message = "Agent APK installation failed for #{name}: #{error}"
    record(path, :stderr, "#{message}\n", &on_output)
    raise "#{message}. Shared log: #{path}"
  end
end
