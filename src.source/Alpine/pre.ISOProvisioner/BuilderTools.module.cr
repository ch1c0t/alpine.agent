private def apk_add_command(packages : Array(String)) : String
  if cache = @package_cache
    cache.apk_add_command(packages)
  else
    "apk add --no-cache #{packages.join(" ")}"
  end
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
