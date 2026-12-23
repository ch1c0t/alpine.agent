private def store_builder_cache : String
  revision = Alpine::ISOProvisioner::SOURCE_REVISION
  [
    "  mkdir -p \"$cache_dir\"",
    "  install -m 755 \"$work/bin/alpine.iso\" \"$cache\"",
    "  (cd \"$cache_dir\" && sha256sum alpine.iso > alpine.iso.sha256)",
    "  manifest_tmp=\"$manifest.tmp.$$\"",
    "  printf 'source: %s\\narchitecture: %s\\nlinkage: static\\n' " +
      "'#{revision}' \"$(uname -m)\" > \"$manifest_tmp\"",
    "  mv -f \"$manifest_tmp\" \"$manifest\"",
    "  rm -rf \"$work\"",
  ].join("\n")
end
