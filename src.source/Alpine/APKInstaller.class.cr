@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@shared_path : String
@package_cache : Alpine::PackageCache?

include Command
include Output
include Install

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @shared_path : String,
  @package_cache : Alpine::PackageCache? = nil
)
end
