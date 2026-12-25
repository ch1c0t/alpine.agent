private def apk_version : String
  "#{@version}_git0~#{@binary.revision}-r0"
end

private def package_command : String
  [
    "apk --sign-key '#{Alpine::BinaryBuilder::PRIVATE_KEY}' mkpkg",
    "--info 'name:#{@binary.package_name}'",
    "--info 'version:#{apk_version}'",
    "--info \"arch:$(apk --print-arch)\"",
    "--info 'description:Agent-built #{@binary.name}'",
    "--files '#{@package_root}'",
    "--output '#{Alpine::BinaryBuilder::SIGNED_APK}'",
  ].join(" \\\n  ")
end
