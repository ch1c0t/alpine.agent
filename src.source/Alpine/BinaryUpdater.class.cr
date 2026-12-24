@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@package_cache : Alpine::PackageCache?
@shared_path : String
include Update
include StagedBinary

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @package_cache : Alpine::PackageCache?,
  @shared_path : String
)
end
