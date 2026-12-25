private def cache_check : String
  [
    "if [ -s \"$package\" ] && [ -s \"$manifest\" ] && \\",
    "  [ -s \"$checksum\" ] && \\",
    "  grep -Fxq 'format: #{Alpine::BinaryBuilder::BUILD_FORMAT}' " +
      "\"$manifest\" && \\",
    "  grep -Fxq 'package: #{@binary.package_name}' " +
      "\"$manifest\" && \\",
    "  grep -Fxq 'version: #{apk_version}' \"$manifest\" && \\",
    "  grep -Fxq 'source: #{@binary.revision}' \"$manifest\" && \\",
    "  grep -Fxq 'definition: #{@binary.fingerprint}' " +
      "\"$manifest\" && \\",
    "  grep -Fxq 'key: #{@key_fingerprint}' \"$manifest\" && \\",
    "  grep -Fxq \"architecture: $architecture\" " +
      "\"$manifest\" && \\",
    "  sha256sum -c \"$checksum\" >/dev/null 2>&1 && \\",
    "  apk --keys-dir '#{Alpine::BinaryBuilder::KEYRING}' " +
      "verify \"$package\" >/dev/null 2>&1 && \\",
    "  apk adbdump --format json \"$package\" > \"$metadata\" && \\",
    "  tr -d '[:space:]' < \"$metadata\" > \"$metadata.compact\" && \\",
    "  grep -Fq '\"name\":\"#{@binary.package_name}\"' " +
      "\"$metadata.compact\" && \\",
    "  grep -Fq '\"version\":\"#{apk_version}\"' " +
      "\"$metadata.compact\" && \\",
    "  grep -Fq \"\\\"arch\\\":\\\"$architecture\\\"\" " +
      "\"$metadata.compact\"; then",
  ].join("\n")
end
