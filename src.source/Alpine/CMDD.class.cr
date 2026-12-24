SOURCE_REPOSITORY = "https://github.com/ch1c0t/cmdd.git"
SOURCE_REVISION = "d33480cae0c40a03217612c60316790983b0e8a8"

BINARY = Alpine::Binary.new(
  name: "cmdd",
  repository: SOURCE_REPOSITORY,
  revision: SOURCE_REVISION,
  target: "src/bin/cmdd.cr",
  install_path: "/usr/local/bin/cmdd",
  shards: true,
  packages: %w(pcre2-static yaml-static)
)
