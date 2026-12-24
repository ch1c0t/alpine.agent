SOURCE_REPOSITORY = "https://github.com/ch1c0t/alpine.iso.git"
SOURCE_REVISION = "14031ad7ec5e31da53b85fd42eb09e443ec53761"

BINARY = Alpine::Binary.new(
  name: "alpine.iso",
  repository: SOURCE_REPOSITORY,
  revision: SOURCE_REVISION,
  target: "src/bin/alpine.iso.cr",
  install_path: "/usr/local/bin/alpine.iso",
  packages: %w(pcre2-static yaml-static)
)

@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@package_cache : Alpine::PackageCache?
@shared_path : String
@binary_builder : Alpine::BinaryBuilder

include ConfigTransfer
include InstallBinary
include BuildExecutable
include Execution
include StageOutput
include BuilderTools
include StagedBuild

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?,
  @shared_path : String
)
  @binary_builder = Alpine::BinaryBuilder.new(BINARY, @package_cache)
  Dir.mkdir_p(@shared_path)
end
