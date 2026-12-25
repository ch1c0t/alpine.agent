private def cache_variables : String
  root = File.join(
    Alpine::BinaryBuilder::CACHE_ROOT, @binary.package_name,
    @binary.revision, @binary.fingerprint, @key_fingerprint, @version
  )
  [
    "architecture=\"$(apk --print-arch)\"",
    "cache_dir='#{root}/'\"$architecture\"",
    "package=\"$cache_dir/#{@binary.package_name}-#{apk_version}.apk\"",
    "manifest=\"$package.manifest\"",
    "checksum=\"$package.sha256\"",
    "metadata='#{Alpine::BinaryBuilder::KEY_ROOT}/package.json'",
  ].join("\n")
end
