private def refresh_public_key : String
  temporary : String = "#{public_path}.tmp.#{Process.pid}"
  run_openssl([
    "rsa", "-in", private_path, "-pubout", "-out", temporary
  ])
  File.chmod(temporary, 0o644)
  File.rename(temporary, public_path)
  File.read(public_path)
ensure
  File.delete(temporary) if File.file?(temporary)
end

private def public_path : String
  File.join(@directory, "agent.rsa.pub")
end
