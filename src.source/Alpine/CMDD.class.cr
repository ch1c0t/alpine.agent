GUEST_PATH = "/usr/local/bin/cmdd"

def self.source(path : String? = nil) : String
  source = path || ENV["CMDD_BINARY"]? ||
    Process.find_executable("cmdd") ||
    raise "cmdd binary not found; put it on PATH or set CMDD_BINARY"
  raise "cmdd binary is not a file: #{source}" unless File.file?(source)
  File.expand_path(source)
end
