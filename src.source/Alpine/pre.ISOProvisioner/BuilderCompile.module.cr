private def compile_builder_command : String
  revision = Alpine::ISOProvisioner::SOURCE_REVISION
  repository = Alpine::ISOProvisioner::SOURCE_REPOSITORY
  [
    "  echo 'Building the pinned alpine.iso executable'",
    "  #{apk_add_command(%w(crystal git binutils gc-static pcre2-static yaml-static ruby-bundler))}",
    "  work=\"/tmp/alpine.iso-#{revision}\"",
    "  rm -rf \"$work\"",
    "  git init \"$work\" >/dev/null 2>&1",
    "  git -C \"$work\" fetch --depth 1 '#{repository}' '#{revision}'",
    "  git -C \"$work\" checkout --detach FETCH_HEAD",
    "  cd \"$work\"",
    "  bundle install",
    "  bundle exec bgem",
    "  mkdir -p bin",
    "  crystal build src/bin/alpine.iso.cr --release --static --no-debug -o bin/alpine.iso",
    "  readelf -l \"$work/bin/alpine.iso\" > \"$work/program.headers\"",
    "  readelf -d \"$work/bin/alpine.iso\" > \"$work/program.dynamic\"",
    "  ! grep -q INTERP \"$work/program.headers\"",
    "  ! grep -q NEEDED \"$work/program.dynamic\"",
  ].join("\n")
end

private def store_builder_cache : String
  revision = Alpine::ISOProvisioner::SOURCE_REVISION
  [
    "  mkdir -p \"$cache_dir\"",
    "  install -m 755 \"$work/bin/alpine.iso\" \"$cache\"",
    "  (cd \"$cache_dir\" && sha256sum alpine.iso > alpine.iso.sha256)",
    "  manifest_tmp=\"$manifest.tmp.$$\"",
    "  printf 'source: %s\\narchitecture: %s\\nlinkage: static\\n' " +
      "'#{revision}' \"$(uname -m)\" > \"$manifest_tmp\"",
    "  mv -f \"$manifest_tmp\" \"$manifest\"",
    "  rm -rf \"$work\"",
  ].join("\n")
end
