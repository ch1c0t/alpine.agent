def apk_add_command(
  cache_directory : String,
  packages : Array(String)
) : String
  unless cache_directory.starts_with?("#{MOUNT_POINT}/")
    message = "APK cache directory must be inside "
    raise ArgumentError.new(message + MOUNT_POINT)
  end
  if packages.empty?
    raise ArgumentError.new("At least one APK package must be provided")
  end
  packages.each do |package|
    unless package.matches?(/\A[a-z0-9][a-z0-9-]*\z/)
      message = "Invalid APK package name: #{package.inspect}"
      raise ArgumentError.new(message)
    end
  end
  [
    "apk", "--cache-dir", cache_directory,
    "--cache-predownload", "add", packages.join(" "),
  ].join(" ")
end
