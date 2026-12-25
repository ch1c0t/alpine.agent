def sign_command : String
  [
    "set -eu", cache_variables,
    package_command,
    "apk --keys-dir '#{Alpine::BinaryBuilder::KEYRING}' " +
      "verify '#{Alpine::BinaryBuilder::SIGNED_APK}'",
    store_package, install_package,
    "echo AGENT_APK_INSTALLED",
  ].join("\n")
end
