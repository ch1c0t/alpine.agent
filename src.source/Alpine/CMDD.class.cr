SOURCE_REPOSITORY = "https://github.com/ch1c0t/cmdd.git"
SOURCE_REVISION = "0e76cd33b884bb85d0527191e85e8148076590c9"

BINARY = Alpine::Binary.new(
  name: "cmdd",
  repository: SOURCE_REPOSITORY,
  revision: SOURCE_REVISION,
  target: "src/bin/cmdd.cr",
  install_path: "/usr/local/bin/cmdd",
  shards: true,
  packages: %w(pcre2-static yaml-static)
)
