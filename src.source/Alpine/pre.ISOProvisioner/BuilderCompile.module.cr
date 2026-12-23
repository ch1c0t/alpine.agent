private def compile_builder_command : String
  revision = Alpine::ISOProvisioner::SOURCE_REVISION
  repository = Alpine::ISOProvisioner::SOURCE_REPOSITORY
  [
    "  echo 'Building the pinned alpine.iso executable'",
    "  #{apk_add_command(builder_compiler_packages)}",
    "  work=\"/tmp/alpine.iso-#{revision}\"",
    "  rm -rf \"$work\"",
    "  git init \"$work\" >/dev/null 2>&1",
    "  git -C \"$work\" fetch --depth 1 '#{repository}' '#{revision}'",
    "  git -C \"$work\" checkout --detach FETCH_HEAD",
    "  cd \"$work\"",
    "  bundle install",
    "  bundle exec bgem",
    "  mkdir -p bin",
    "  crystal build src/bin/alpine.iso.cr --release --static " +
      "--no-debug -o bin/alpine.iso",
    "  readelf -l \"$work/bin/alpine.iso\" > \"$work/program.headers\"",
    "  readelf -d \"$work/bin/alpine.iso\" > \"$work/program.dynamic\"",
    "  ! grep -q INTERP \"$work/program.headers\"",
    "  ! grep -q NEEDED \"$work/program.dynamic\"",
  ].join("\n")
end
