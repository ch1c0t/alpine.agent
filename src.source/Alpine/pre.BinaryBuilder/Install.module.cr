private def install_package : String
  [
    "apk del '#{@binary.package_name}' >/dev/null 2>&1 || true",
    "apk --keys-dir '#{KEYRING}' add --no-network \"$package\"",
  ].join("\n")
end
