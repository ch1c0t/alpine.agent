@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@shared_path : String
@package_cache : Alpine::PackageCache?
@binary_updater : BinaryUpdateService

include Command
include Output
include Install

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @shared_path : String,
  @package_cache : Alpine::PackageCache? = nil,
  binary_updater : BinaryUpdateService? = nil
)
  @binary_updater = binary_updater ||
    BinaryUpdater.new(@guest_agent, @package_cache, @shared_path)
end
