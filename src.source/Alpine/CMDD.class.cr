SOURCE_REPOSITORY = "https://github.com/ch1c0t/cmdd.git"
SOURCE_REVISION = "ad4b7233c0f52abfed0d37cfc1f3cf8bed5e1adf"

BINARY = Alpine::Binary.new(
  name: "cmdd",
  repository: SOURCE_REPOSITORY,
  revision: SOURCE_REVISION,
  target: "src/bin/cmdd.cr",
  install_path: "/usr/local/bin/cmdd",
  shards: true,
  packages: %w(pcre2-static yaml-static)
)
