private def builder_cache_variables : String
  root = Alpine::ISOProvisioner::CACHE_ROOT
  revision = Alpine::ISOProvisioner::SOURCE_REVISION
  [
    "cache_dir=\"#{root}/#{revision}/$(uname -m)\"",
    "cache=\"$cache_dir/alpine.iso\"",
    "manifest=\"$cache.manifest\"",
    "checksum=\"$cache.sha256\"",
  ].join("\n")
end

private def builder_cache_condition : String
  revision = Alpine::ISOProvisioner::SOURCE_REVISION
  [
    "if [ ! -s \"$cache\" ] || [ ! -f \"$manifest\" ] || \\",
    "  [ ! -f \"$checksum\" ] || \\",
    "  ! grep -qx 'source: #{revision}' \"$manifest\" || \\",
    "  ! grep -qx \"architecture: $(uname -m)\" \"$manifest\" || \\",
    "  ! grep -qx 'linkage: static' \"$manifest\" || \\",
    cache_checksum_condition,
  ].join("\n")
end

private def cache_checksum_condition : String
  [
    "  ! (cd \"$cache_dir\" && sha256sum -c ",
    "\"$(basename \"$checksum\")\" >/dev/null 2>&1); then",
  ].join("")
end
