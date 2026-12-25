private def install_package : String
  [
    "apk del '#{@binary.package_name}' >/dev/null 2>&1 || true",
    "apk --no-network --force-non-repository --keys-dir " +
      "'#{Alpine::BinaryBuilder::KEYRING}' add \"$package\"",
  ].join("\n")
end
