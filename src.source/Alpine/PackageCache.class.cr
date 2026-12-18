class PackageCache
  MOUNT_POINT = "/mnt/shared"

  getter host_directory : String
  getter guest_directory : String

  def self.iso_coordinates(iso_path : String) : Tuple(String, String)?
    match = File.basename(iso_path).match(/\\Aalpine-(?:virt|extended)-(\\d+\\.\\d+\\.\\d+)-([a-z0-9_]+)\\.iso\\z/)
    return nil unless match

    {match[1], match[2]}
  end

  def self.relative_path(version : String, architecture : String) : String
    match = version.match(/\\A(\\d+)\\.(\\d+)(?:\\.\\d+)?\\z/)
    raise ArgumentError.new("Invalid Alpine version: #{version.inspect}") unless match
    raise ArgumentError.new("Invalid Alpine architecture: #{architecture.inspect}") unless architecture.matches?(/\\A[a-z0-9_]+\\z/)

    architecture_directory = architecture.gsub("_", "-")
    File.join("alpine", "apk-cache", "v#{match[1]}.#{match[2]}", architecture_directory)
  end

  def self.for_iso(shared_path : String, iso_path : String) : PackageCache?
    coordinates = iso_coordinates(iso_path)
    return nil unless coordinates

    new(shared_path, coordinates[0], coordinates[1])
  end

  def self.apk_add_command(cache_directory : String, packages : Array(String)) : String
    unless cache_directory.starts_with?("#{MOUNT_POINT}/")
      raise ArgumentError.new("APK cache directory must be inside #{MOUNT_POINT}")
    end

    raise ArgumentError.new("At least one APK package must be provided") if packages.empty?
    packages.each do |package|
      unless package.matches?(/\\A[a-z0-9][a-z0-9-]*\\z/)
        raise ArgumentError.new("Invalid APK package name: #{package.inspect}")
      end
    end

    "apk --cache-dir #{cache_directory} --cache-predownload add #{packages.join(" ")}"
  end

  def initialize(shared_path : String, version : String, architecture : String)
    relative_path = self.class.relative_path(version, architecture)
    @host_directory = File.join(shared_path, relative_path)
    @guest_directory = File.join(MOUNT_POINT, relative_path)
    Dir.mkdir_p(@host_directory)
  end

  def apk_add_command(packages : Array(String)) : String
    self.class.apk_add_command(@guest_directory, packages)
  end
end
