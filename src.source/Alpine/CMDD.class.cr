SHARED_RELATIVE_PATH = "alpine/bin/cmdd"
GUEST_SHARED_PATH = "/mnt/shared/alpine/bin/cmdd"
GUEST_PATH = "/usr/local/bin/cmdd"

def self.stage(shared_path : String, source_path : String? = nil) : String
  source = source_path || ENV["CMDD_BINARY"]? ||
    Process.find_executable("cmdd") ||
    raise "cmdd binary not found; put it on PATH or set CMDD_BINARY"
  raise "cmdd binary is not a file: #{source}" unless File.file?(source)
  target = File.join(shared_path, SHARED_RELATIVE_PATH)
  Dir.mkdir_p(File.dirname(target))
  File.copy(source, target)
  File.chmod(target, 0o755)
  target
end
