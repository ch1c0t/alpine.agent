def iso_coordinates(iso_path : String) : Tuple(String, String)?
  pattern = [
    "\\Aalpine-(?:virt|extended)-",
    "(\\d+\\.\\d+\\.\\d+)-([a-z0-9_]+)\\.iso\\z",
  ].join
  match = File.basename(iso_path).match(Regex.new(pattern))
  return nil unless match
  {match[1], match[2]}
end

def relative_path(version : String, architecture : String) : String
  match = version.match(/\A(\d+)\.(\d+)(?:\.\d+)?\z/)
  unless match
    raise ArgumentError.new("Invalid Alpine version: #{version.inspect}")
  end
  valid = architecture.matches?(/\A[a-z0-9_]+\z/)
  raise ArgumentError.new("Invalid Alpine architecture") unless valid
  File.join(
    "alpine", "apk-cache", "v#{match[1]}.#{match[2]}", architecture
  )
end

def for_iso(shared_path : String, iso_path : String) : PackageCache?
  coordinates = iso_coordinates(iso_path)
  return nil unless coordinates
  new(shared_path, coordinates[0], coordinates[1])
end
