private def install_package : String
  [
    "apk del '#{@binary.package_name}' >/dev/null 2>&1 || true",
    "apk --no-network --keys-dir " +
      "'#{Alpine::BinaryBuilder::KEYRING}' add \"$package\"",
  ].join("\n")
end
