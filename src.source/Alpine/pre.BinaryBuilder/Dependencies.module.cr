def apk_add_command(packages : Array(String)) : String
  list = packages.join(" ")
  [
    "release=\"$(cut -d. -f1,2 /etc/alpine-release)\"",
    "mirror='https://dl-cdn.alpinelinux.org/alpine/v'\"$release\"",
    "apk_repositories=\"-X $mirror/main -X $mirror/community\"",
    "apk_cache='/mnt/shared/alpine/apk-cache/v'" +
      "\"$release\"/$(apk --print-arch)",
    "mkdir -p \"$apk_cache\"; " +
      "cache_link=\"$(readlink /etc/apk/cache 2>/dev/null || true)\"",
    "if [ \"$cache_link\" != \"$apk_cache\" ]; then",
    "  if [ -d /etc/apk/cache ]; then " +
      "cp -a /etc/apk/cache/. \"$apk_cache/\"; fi",
    "  rm -rf /etc/apk/cache && " +
      "ln -s \"$apk_cache\" /etc/apk/cache",
    "fi",
    "if apk $apk_repositories --no-network --cache-dir " +
      "\"$apk_cache\" --cache-predownload add #{list}; then :",
    "else",
    "  echo 'Refreshing Alpine indexes for build dependencies'",
    "  apk $apk_repositories --cache-dir \"$apk_cache\" update",
    "  apk $apk_repositories --cache-dir \"$apk_cache\" " +
      "--cache-predownload add #{list}",
    "fi",
  ].join("\n")
end
private def compiler_packages : Array(String)
  packages = %w(apk-tools binutils git) + @binary.packages
  if @binary.rust?
    packages << "rust"
  else
    packages.concat(%w(crystal gc-static))
    packages << "shards" if @binary.shards
  end
  packages.uniq.sort
end
