private def install_command(name, repo, version) : String
  tag = "v#{version}"
  root = "https://github.com/#{repo}/releases/download/#{tag}"
  apk = "#{root}/#{name}-x86_64.apk"
  key_url = "#{root}/#{name}.rsa.pub"
  key = "/etc/apk/keys/#{name}-#{version}.rsa.pub"
  [
    "set -eu",
    "key='#{key}'",
    "tmp=\"$key.tmp.$$\"",
    "wget -qO \"$tmp\" '#{key_url}'",
    "chmod 644 \"$tmp\"",
    "mv -f \"$tmp\" \"$key\"",
    apk_add_command(apk),
  ].join("\n")
end

private def apk_add_command(url : String) : String
  if cache = @package_cache
    "apk --cache-dir '#{cache.guest_directory}' " +
      "--cache-predownload add --upgrade '#{url}'"
  else
    "apk add --no-cache --upgrade '#{url}'"
  end
end
