def build_cmdd_command : String
  packages = if cache = @package_cache
    cache.apk_add_command([
      "crystal", "shards", "git", "gc-static", "pcre2-static", "yaml-static"
    ])
  else
    "apk add crystal shards git gc-static pcre2-static yaml-static"
  end
  [
    packages,
    "work=/tmp/cmdd-#{Alpine::CMDD::SOURCE_REVISION} && rm -rf \"$work\"",
    "git clone #{Alpine::CMDD::SOURCE_REPOSITORY} \"$work\"",
    "git -C \"$work\" checkout --detach " +
      Alpine::CMDD::SOURCE_REVISION,
    "cd \"$work\" && mkdir -p bin && shards install && " +
      "crystal build src/bin/cmdd.cr --release --static " +
      "--no-debug -o bin/cmdd",
    "linkage=\"$(ldd bin/cmdd 2>&1)\"",
    "printf '%s\\n' \"$linkage\"",
    "printf '%s\\n' \"$linkage\" | grep -q 'statically linked'",
    "mkdir -p \"$(dirname \"$cache\")\"",
    "artifact_tmp=\"$(mktemp \"$cache.tmp.XXXXXX\")\" && " +
      "cp bin/cmdd \"$artifact_tmp\"",
    "chmod 755 \"$artifact_tmp\" && mv -f \"$artifact_tmp\" \"$cache\"",
    "checksum_tmp=\"$(mktemp \"$checksum.tmp.XXXXXX\")\" && " +
      "sha256sum \"$cache\" > \"$checksum_tmp\"",
    "mv -f \"$checksum_tmp\" \"$checksum\"",
    "manifest_tmp=\"$(mktemp \"$manifest.tmp.XXXXXX\")\"",
    "printf 'source: %s\\narchitecture: %s\\n' " +
      "'#{Alpine::CMDD::SOURCE_REVISION}' \"$(uname -m)\" " +
      "> \"$manifest_tmp\"",
    "printf 'crystal: %s\\nlinkage: static\\n' " +
      "\"$(crystal --version | head -n 1)\" >> \"$manifest_tmp\"",
    "mv -f \"$manifest_tmp\" \"$manifest\" && rm -rf \"$work\"",
  ].join(" && ")
end
