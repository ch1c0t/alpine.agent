private def ensure_private_key : Nil
  temporary = "#{private_path}.tmp.#{Process.pid}"
  create_private_key(temporary)
end

private def create_private_key(temporary : String) : Nil
  unless File.file?(private_path)
    run_openssl(["genrsa", "-out", temporary, "2048"])
    File.chmod(temporary, 0o600)
    File.rename(temporary, private_path)
  end
  File.chmod(private_path, 0o600)
ensure
  File.delete(temporary) if File.file?(temporary)
end

private def run_openssl(arguments : Array(String)) : Nil
  status = Process.run("openssl", arguments,
    output: Process::Redirect::Close,
    error: Process::Redirect::Close)
  raise "OpenSSL failed to manage Agent signing key" unless
    status.success?
end
