private def install_package : String
  [
    "apk del '#{@binary.package_name}' >/dev/null 2>&1 || true",
    "install -d -m 755 '#{Alpine::BinaryBuilder::INSTALL_KEYRING}'",
    "cp -a /etc/apk/keys/. " +
      "'#{Alpine::BinaryBuilder::INSTALL_KEYRING}/'",
    "install -m 644 '#{Alpine::BinaryBuilder::KEYRING}/agent.rsa.pub' " +
      "'#{Alpine::BinaryBuilder::INSTALL_KEYRING}/agent.rsa.pub'",
    "apk --no-network --force-non-repository --keys-dir " +
      "'#{Alpine::BinaryBuilder::INSTALL_KEYRING}' add \"$package\"",
  ].join("\n")
end
