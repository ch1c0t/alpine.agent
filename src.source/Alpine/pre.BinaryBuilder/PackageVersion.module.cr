private def apk_version : String
  "#{@version}_git0~#{@binary.revision}-r0"
end

private def package_command : String
  [
    "install -Dm755 '#{@work}/bin/#{@binary.name}' " +
      "'#{@package_root}#{@binary.install_path}'",
    "apk mkpkg",
    "--info 'name:#{@binary.package_name}'",
    "--info 'version:#{apk_version}'",
    "--info \"arch:$(apk --print-arch)\"",
    "--info 'description:Agent-built #{@binary.name}'",
    "--files '#{@package_root}'",
    "--output '#{UNSIGNED_APK}'",
  ].join(" \\\n  ")
end
