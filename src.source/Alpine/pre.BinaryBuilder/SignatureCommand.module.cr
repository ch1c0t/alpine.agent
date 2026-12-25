def sign_command : String
  [
    "set -eu", cache_variables,
    "test -s '#{UNSIGNED_APK}'",
    "apk --sign-key '#{PRIVATE_KEY}' adbsign '#{UNSIGNED_APK}'",
    "apk --keys-dir '#{KEYRING}' verify '#{UNSIGNED_APK}'",
    store_package, install_package,
    "echo AGENT_APK_INSTALLED",
  ].join("\n")
end
