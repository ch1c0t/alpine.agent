private def apk_add_command(packages : Array(String)) : String
  Alpine::BinaryBuilder.apk_add_command(packages, @package_cache)
end

private def shell_quote(value : String) : String
  "'" + value.gsub("'", "'\\''") + "'"
end

private def build_tools_command : String
  packages = %w(
    alpine-sdk alpine-conf git grub-efi mtools squashfs-tools
    xorriso openssl coreutils fakeroot
  )
  apk_add_command(packages)
end
