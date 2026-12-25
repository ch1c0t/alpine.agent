private def compile_commands : Array(String)
  commands = @binary.rust? ? rust_commands : crystal_commands
  commands + [
    "  echo 'Compilation completed'",
    "  echo 'Verifying static linkage'",
    "  readelf -l 'bin/#{@binary.name}' > program.headers",
    "  readelf -d 'bin/#{@binary.name}' > program.dynamic",
    "  ! grep -q INTERP program.headers",
    "  ! grep -q NEEDED program.dynamic",
    "  echo 'Static linkage verified'",
  ]
end

private def rust_commands : Array(String)
  [
    "  version=\"$(rustc --version)\"",
    "  host=\"$(rustc -vV | sed -n 's/^host: //p')\"",
    "  RUSTC_VERSION=\"$version\" RUSTC_HOST=\"$host\" \\",
    "    rustc --edition=2021 -C opt-level=1 \\",
    "    -C target-feature=+crt-static " +
      "'#{@binary.target}' -o 'bin/#{@binary.name}'",
  ]
end

private def crystal_commands : Array(String)
  [
    "  crystal build '#{@binary.target}' --release --static " +
      "--no-debug -o 'bin/#{@binary.name}'",
  ]
end
