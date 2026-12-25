private def store_commands : Array(String)
  [
    "  echo 'Storing cached binary'",
    "  mkdir -p \"$cache_dir\"",
    "  cache_tmp=\"$cache.tmp.$$\"",
    "  install -m 755 'bin/#{@binary.name}' \"$cache_tmp\"",
    "  mv -f \"$cache_tmp\" \"$cache\"",
    "  (cd \"$cache_dir\" && sha256sum '#{@binary.name}' " +
      "> '#{@binary.name}.sha256')",
    "  compiler_version=\"$(#{@binary.compiler_name} --version | " +
      "sed -n '1p')\"",
    "  manifest_tmp=\"$manifest.tmp.$$\"",
    manifest_command,
    "  mv -f \"$manifest_tmp\" \"$manifest\"",
    "  echo 'Cached binary stored'",
    "  cd /",
  ]
end

private def manifest_command : String
  [
    "  printf 'format: %s\\nsource: %s\\narchitecture: %s\\n' " +
      "'#{BUILD_FORMAT}' '#{@binary.revision}' \"$(uname -m)\" > " +
      "\"$manifest_tmp\"",
    "  printf 'linkage: static\\ndefinition: %s\\ncompiler: %s\\n' " +
      "'#{@binary.fingerprint}' \"$compiler_version\" >> " +
      "\"$manifest_tmp\"",
  ].join("\n")
end
