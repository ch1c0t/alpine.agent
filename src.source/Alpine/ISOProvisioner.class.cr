SOURCE_REPOSITORY = "https://github.com/ch1c0t/alpine.iso.git"
SOURCE_REVISION = "b544bfc3942b1ab862f79ca54066684f8f80442e"
CACHE_ROOT = "/mnt/shared/alpine/bin/alpine.iso"

@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@package_cache : Alpine::PackageCache?
@shared_path : String

include ConfigTransfer
include Installation
include Execution

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?,
  @shared_path : String
)
  Dir.mkdir_p(@shared_path)
  directory = File.join(
    @shared_path, "alpine", "bin", "alpine.iso", SOURCE_REVISION
  )
  Dir.mkdir_p(directory)
end
