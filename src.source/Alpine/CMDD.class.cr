SOURCE_REPOSITORY = "https://github.com/ch1c0t/cmdd.git"
SOURCE_REVISION = "7b0351dd06edd1aa540d02d773731f5a1666e0bb"

BINARY = Alpine::Binary.new(
  name: "cmdd",
  repository: SOURCE_REPOSITORY,
  revision: SOURCE_REVISION,
  target: "src/bin/cmdd.cr",
  install_path: "/usr/local/bin/cmdd",
  shards: true,
  packages: %w(pcre2-static yaml-static)
)
