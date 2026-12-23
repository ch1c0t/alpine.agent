private def compile_commands : Array(String)
  [
    "  mkdir -p bin",
    "  crystal build '#{@binary.target}' --release --static " +
      "--no-debug -o 'bin/#{@binary.name}'",
    "  echo 'Compilation completed'",
    "  echo 'Verifying static linkage'",
    "  readelf -l 'bin/#{@binary.name}' > program.headers",
    "  readelf -d 'bin/#{@binary.name}' > program.dynamic",
    "  ! grep -q INTERP program.headers",
    "  ! grep -q NEEDED program.dynamic",
    "  echo 'Static linkage verified'",
  ]
end
