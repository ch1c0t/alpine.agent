private def install_command(name, apk_path) : String
  cache = @package_cache.not_nil!
  guest_apk = File.join(cache.guest_directory, File.basename(apk_path))
  guest_key = File.join(cache.guest_directory, "#{name}.rsa.pub")
  key_path = "/etc/apk/keys/#{name}.rsa.pub"
  [
    "set -eu",
    "install -m 644 '#{guest_key}' '#{key_path}'",
    apk_add_command(guest_apk),
  ].join("\n")
end

private def apk_add_command(path : String) : String
  cache = @package_cache.not_nil!
  "apk --cache-dir '#{cache.guest_directory}' " +
    "--cache-predownload add --upgrade '#{path}'"
end
