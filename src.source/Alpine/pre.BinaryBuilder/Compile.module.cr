private def compile_command : String
  if @binary.rust?
    rust_command
  else
    "crystal build '#{@binary.target}' --release --static " +
      "--no-debug -o 'bin/#{@binary.name}'"
  end
end

private def rust_command : String
  [
    "version=\"$(rustc --version)\"",
    "host=\"$(rustc -vV | sed -n 's/^host: //p')\"",
    "RUSTC_VERSION=\"$version\" RUSTC_HOST=\"$host\" \\",
    "  rustc --edition=2021 -C opt-level=1 \\",
    "  -C target-feature=+crt-static \\",
    "  '#{@binary.target}' -o 'bin/#{@binary.name}'",
  ].join("\n")
end

private def verify_static : String
  [
    "test -s '#{@work}/bin/#{@binary.name}'",
    "readelf -l '#{@work}/bin/#{@binary.name}' > " +
      "'#{@work}/program.headers'",
    "readelf -d '#{@work}/bin/#{@binary.name}' > " +
      "'#{@work}/program.dynamic'",
    "! grep -q INTERP '#{@work}/program.headers'",
    "! grep -q NEEDED '#{@work}/program.dynamic'",
  ].join("\n")
end
