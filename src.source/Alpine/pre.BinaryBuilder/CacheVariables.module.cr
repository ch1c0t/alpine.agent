private def cache_variables : String
  root = File.join(
    CACHE_ROOT, @binary.package_name, @binary.revision,
    @binary.fingerprint, @key_fingerprint, @version
  )
  [
    "architecture=\"$(uname -m)\"",
    "cache_dir='#{root}/'\"$architecture\"",
    "package=\"$cache_dir/#{@binary.package_name}-#{apk_version}.apk\"",
    "manifest=\"$package.manifest\"",
    "checksum=\"$package.sha256\"",
  ].join("\n")
end
