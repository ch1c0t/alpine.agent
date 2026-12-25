private def cache_variables : String
  root = File.join(CACHE_ROOT, @binary.name, @binary.revision)
  [
    "cache_dir='#{root}'/$(uname -m)",
    "cache=\"$cache_dir/#{@binary.name}\"",
    "manifest=\"$cache.manifest\"",
    "checksum=\"$cache.sha256\"",
    "compiler_version=\"$(#{@binary.compiler_name} --version " +
      "2>/dev/null | sed -n '1p' || true)\"",
    "compiler_matches=true",
    "if [ -n \"$compiler_version\" ] && [ -f \"$manifest\" ]; then",
    "  grep -Fxq \"compiler: $compiler_version\" " +
      "\"$manifest\" || compiler_matches=false",
    "fi",
  ].join("\n")
end

private def cache_condition : String
  [
    "if [ ! -s \"$cache\" ] || [ ! -x \"$cache\" ] || \\",
    "  [ ! -f \"$manifest\" ] || [ ! -f \"$checksum\" ] || \\",
    "  ! grep -Fxq 'format: #{BUILD_FORMAT}' \"$manifest\" || \\",
    "  ! grep -Fxq 'source: #{@binary.revision}' \"$manifest\" || \\",
    "  ! grep -Fxq \"architecture: $(uname -m)\" " +
      "\"$manifest\" || \\",
    "  ! grep -Fxq 'linkage: static' \"$manifest\" || \\",
    "  ! grep -Fxq 'definition: #{@binary.fingerprint}' " +
      "\"$manifest\" || \\",
    "  [ \"$compiler_matches\" != true ] || \\",
    "  ! (cd \"$cache_dir\" && sha256sum -c " +
      "\"$(basename \"$checksum\")\" >/dev/null 2>&1); then",
  ].join("\n")
end
