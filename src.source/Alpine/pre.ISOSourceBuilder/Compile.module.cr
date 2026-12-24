private def compile(
  revision : String,
  &on_output : String ->
) : Nil
  yield("Installing alpine.iso dependencies...\n")
  run_command("shards", ["install"], @checkout_path, &on_output)
  directory = File.dirname(@staged_path)
  Dir.mkdir_p(directory)
  temporary = "#{@staged_path}.tmp-#{Process.pid}"
  begin
    arguments = [
      "build", "src/bin/alpine.iso.cr",
      "--release", "--static", "--no-debug", "-o", temporary,
    ]
    yield("Building static alpine.iso executable...\n")
    run_command("crystal", arguments, @checkout_path, &on_output)
    yield("Verifying static executable...\n")
    verify_static_binary(temporary)
    File.chmod(temporary, 0o755)
    File.rename(temporary, @staged_path)
    revision_path = File.join(directory, "revision")
    File.write("#{revision_path}.tmp", "#{revision}\n")
    File.rename("#{revision_path}.tmp", revision_path)
    yield("Installed host-built alpine.iso #{revision}\n")
  ensure
    File.delete(temporary) if File.file?(temporary)
  end
end

private def verify_static_binary(path : String) : Nil
  headers = capture_command("readelf", ["-l", path])
  dynamic = capture_command("readelf", ["-d", path])
  raise "alpine.iso binary is not static" if
    headers.includes?("INTERP") || dynamic.includes?("NEEDED")
end
