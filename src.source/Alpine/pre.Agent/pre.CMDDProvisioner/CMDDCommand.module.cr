def cmdd_command : String
  [
    "set -eu",
    "printf '%s\\n' 'Checking static cmdd cache'",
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
    "printf '%s\\n' 'Cache miss; building static cmdd'",
    build_cmdd_command,
    "else",
    "printf '%s\\n' 'Using cached static cmdd binary'",
    "fi",
    "cp \"$cache\" \"$temporary\"",
    "chmod 755 \"$temporary\"",
    "mv -f \"$temporary\" #{Alpine::CMDD::GUEST_PATH}",
    "printf '%s\\n' 'Installed static cmdd binary'",
  ].join("\n")
end
