@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@shared_path : String
@package_cache : Alpine::PackageCache?
@binary_updater : BinaryUpdater

include Command
include Output
include Install
include CacheLookup
include LogPath
include SourceBuild
include CachedInstall

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @shared_path : String,
  @package_cache : Alpine::PackageCache? = nil,
  binary_updater : BinaryUpdater? = nil
)
  @binary_updater = binary_updater ||
    BinaryUpdater.new(@guest_agent, @package_cache, @shared_path)
end
