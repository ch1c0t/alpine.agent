private def create_run_directory(runs : String) : String
  prefix = "#{Time.utc.to_s("%Y%m%dT%H%M%S")}-#{Process.pid}"
  suffix = 0
  loop do
    id = suffix == 0 ? prefix : "#{prefix}-#{suffix}"
    directory = File.join(runs, id)
    unless Dir.exists?(directory)
      Dir.mkdir(directory, 0o700)
      return id
    end
    suffix += 1
  end
end

private def update_latest(base : String) : Nil
  temporary = File.join(base, ".latest-#{@id}")
  File.symlink(File.join("runs", @id), temporary)
  File.rename(temporary, File.join(base, "latest"))
end

private def timestamp : String
  Time.utc.to_s("%Y-%m-%dT%H:%M:%SZ")
end
