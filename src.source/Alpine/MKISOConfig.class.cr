DEFAULT_OUTPUT_DIR = "~/Downloads/ISOs"
DEFAULT_FILENAME = "alpine-custom.iso"
@output_dir : String
@filename : String

getter output_dir : String
getter filename : String

include HostPath
include GuestCopy

def initialize(@output_dir : String, @filename : String)
  validate!
end

def self.read(path : String) : MKISOConfig
  root = YAML.parse(File.read(path)).as_h
  iso = root["iso"]?.try(&.as_h)
  output = iso.try { |v| v["output_dir"]?.try(&.as_s) }
  filename = iso.try { |v| v["filename"]?.try(&.as_s) }
  new(output || DEFAULT_OUTPUT_DIR, filename || DEFAULT_FILENAME)
end

private def validate! : Nil
  raise "ISO output directory is empty" if @output_dir.strip.empty?
  valid = @filename.matches?(/\A[A-Za-z0-9][A-Za-z0-9_.-]*\.iso\z/)
  raise "Invalid ISO filename: #{@filename}" unless valid
end
