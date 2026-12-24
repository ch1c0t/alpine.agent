DEFAULT_OUTPUT_DIR = "~/Downloads/ISOs"
DEFAULT_FILENAME = "alpine-custom.iso"
DEFAULT_CONFIG = DefaultConfig::TEXT
@output_dir : String
@filename : String

getter output_dir : String
getter filename : String

include HostPath
include GuestCopy
extend Read
extend ResolveFilename
extend TimestampedFilename
extend GuestBuild

def initialize(@output_dir : String, @filename : String)
  validate!
end

private def validate! : Nil
  raise "ISO output directory is empty" if @output_dir.strip.empty?
  valid = @filename.matches?(/\A[A-Za-z0-9][A-Za-z0-9_.-]*\.iso\z/)
  raise "Invalid ISO filename: #{@filename}" unless valid
end
