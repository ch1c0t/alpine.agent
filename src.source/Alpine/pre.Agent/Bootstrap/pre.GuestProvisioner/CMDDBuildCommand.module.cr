def build_cmdd_command : String
  packages = if cache = @package_cache
    cache.apk_add_command([
      "crystal", "shards", "git", "binutils",
      "gc-static", "pcre2-static", "yaml-static"
    ])
  else
    "apk add crystal shards git binutils " +
      "gc-static pcre2-static yaml-static"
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
    "readelf -l bin/cmdd > /tmp/cmdd.phdr && " +
      "readelf -d bin/cmdd > /tmp/cmdd.dynamic",
    "! grep -q INTERP /tmp/cmdd.phdr",
    "! grep -q NEEDED /tmp/cmdd.dynamic",
    "mkdir -p \"$(dirname \"$cache\")\" && " +
      "install -m 755 bin/cmdd \"$cache\"",
    "sha256sum \"$cache\" > \"$checksum\"",
    "manifest_tmp=\"$(mktemp \"$manifest.tmp.XXXXXX\")\"",
    "printf 'source: %s\\narchitecture: %s\\nlinkage: static\\n' " +
      "'#{Alpine::CMDD::SOURCE_REVISION}' \"$(uname -m)\" " +
      "> \"$manifest_tmp\"",
    "mv -f \"$manifest_tmp\" \"$manifest\" && rm -rf \"$work\"",
  ].join(" && ")
end
