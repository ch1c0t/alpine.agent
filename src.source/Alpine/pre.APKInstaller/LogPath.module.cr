def log_path(name : String) : String
  File.join(@shared_path, "alpine", "packages", name,
    @run.id, "install.log")
end
