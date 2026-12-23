SOURCE_REPOSITORY = "https://github.com/ch1c0t/alpine.iso.git"
SOURCE_REVISION = "0f1fcb8943ee229b91e6926b2504fccf63b9ac2b"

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
