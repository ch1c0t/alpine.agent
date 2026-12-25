private def store_package : String
  [
    "mkdir -p \"$cache_dir\"",
    "cache_tmp=\"$package.tmp.$$\"",
    "install -m 644 '#{Alpine::BinaryBuilder::SIGNED_APK}' " +
      "\"$cache_tmp\"",
    "mv -f \"$cache_tmp\" \"$package\"",
    "checksum_tmp=\"$checksum.tmp.$$\"",
    "sha256sum \"$package\" > \"$checksum_tmp\"",
    "mv -f \"$checksum_tmp\" \"$checksum\"",
    "compiler_version=\"$(#{@binary.compiler_name} --version | " +
      "sed -n '1p')\"",
    "shards_version=\"$(shards --version 2>/dev/null || true)\"",
    "manifest_tmp=\"$manifest.tmp.$$\"",
    manifest_fields,
    "mv -f \"$manifest_tmp\" \"$manifest\"",
  ].join("\n")
end

private def manifest_fields : String
  [
    "printf 'format: %s\\npackage: %s\\nversion: %s\\nsource: %s\\n' " +
      "'#{Alpine::BinaryBuilder::BUILD_FORMAT}' " +
      "'#{@binary.package_name}' '#{apk_version}' " +
      "'#{@binary.revision}' > \"$manifest_tmp\"",
    "printf 'definition: %s\\narchitecture: %s\\nkey: %s\\n' " +
      "'#{@binary.fingerprint}' \"$architecture\" " +
      "'#{@key_fingerprint}' >> \"$manifest_tmp\"",
    "printf 'compiler: %s\\nshards: %s\\n' " +
      "\"$compiler_version\" \"$shards_version\" " +
      ">> \"$manifest_tmp\"",
  ].join("\n")
end
