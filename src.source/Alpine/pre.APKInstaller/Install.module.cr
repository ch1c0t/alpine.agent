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

