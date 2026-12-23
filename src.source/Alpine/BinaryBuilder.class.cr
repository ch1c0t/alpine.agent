CACHE_ROOT = "/mnt/shared/alpine/bin"
BUILD_FORMAT = "1"
COMMON_PACKAGES = %w(crystal git binutils gc-static)

@binary : Binary
@package_cache : PackageCache?

getter binary : Binary

include Cache
include Compile
include Store
include Build
include Dependencies
include Install

def initialize(
  @binary : Binary,
  @package_cache : PackageCache? = nil
)
end

def command : String
  [
    "set -eu",
    cache_variables,
    cache_condition,
    build,
    "else",
    "  echo 'Using cached static #{@binary.name} binary'",
    "fi",
    install,
  ].join("\n")
end
