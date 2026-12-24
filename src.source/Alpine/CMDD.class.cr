SOURCE_REPOSITORY = "https://github.com/ch1c0t/cmdd.git"
SOURCE_REVISION = "b6348df393e94fef72904f0816e26c6f042a70c5"

BINARY = Alpine::Binary.new(
  name: "cmdd",
  repository: SOURCE_REPOSITORY,
  revision: SOURCE_REVISION,
  target: "src/bin/cmdd.cr",
  install_path: "/usr/local/bin/cmdd",
  shards: true,
  packages: %w(pcre2-static yaml-static)
)
