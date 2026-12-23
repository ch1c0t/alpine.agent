include BuilderCache
include BuilderCompile
include BuilderStore
include BuilderTools

private def install_builder_command : String
  [
    "set -eu",
    builder_cache_variables,
    builder_cache_condition,
    compile_builder_command,
    store_builder_cache,
    "else",
    "  echo 'Using cached alpine.iso executable'",
    "fi",
    "cd /",
    "temporary=\"/usr/local/bin/.alpine.iso.$$\"",
    "cp \"$cache\" \"$temporary\"",
    "chmod 755 \"$temporary\"",
    "mv -f \"$temporary\" /usr/local/bin/alpine.iso",
  ].join("\n")
end
