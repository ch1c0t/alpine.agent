def cmdd_command : String
  [
    "set -eu",
    "cache=\"#{Alpine::CMDD::CACHE_ROOT}/" +
      "#{Alpine::CMDD::SOURCE_REVISION}/$(uname -m)/cmdd\"",
    "manifest=\"$cache.manifest\"",
    "checksum=\"$cache.sha256\"",
    "temporary=\"/usr/local/bin/.cmdd.$$\"",
    "if [ ! -x \"$cache\" ] || [ ! -f \"$manifest\" ] || " +
      "[ ! -f \"$checksum\" ] || ! grep -qx " +
      "'source: #{Alpine::CMDD::SOURCE_REVISION}' \"$manifest\" || " +
      "! grep -qx \"architecture: $(uname -m)\" \"$manifest\" || " +
      "! grep -qx 'linkage: static' \"$manifest\" || " +
      "! (cd \"$(dirname \"$cache\")\" && " +
      "sha256sum -c \"$(basename \"$checksum\")\"); then",
    build_cmdd_command,
    "fi",
    "cp \"$cache\" \"$temporary\"",
    "chmod 755 \"$temporary\"",
    "mv -f \"$temporary\" #{Alpine::CMDD::GUEST_PATH}",
  ].join("\n")
end
