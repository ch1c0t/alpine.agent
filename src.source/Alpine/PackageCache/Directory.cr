def initialize(
  shared_path : String,
  version : String,
  architecture : String
)
  relative = self.class.relative_path(version, architecture)
  @host_directory = File.join(shared_path, relative)
  @guest_directory = File.join(MOUNT_POINT, relative)
  Dir.mkdir_p(@host_directory)
end

def apk_add_command(packages : Array(String)) : String
  self.class.apk_add_command(@guest_directory, packages)
end
