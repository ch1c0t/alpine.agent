@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@package_cache : Alpine::PackageCache?
@shared_path : String
@apk_installer : APKInstaller

include ConfigTransfer
include Execution
include StageOutput
include StagedBuild
include InstallBinary

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?,
  @shared_path : String,
  apk_installer : APKInstaller? = nil
)
  @apk_installer = apk_installer ||
    APKInstaller.new(@guest_agent, @run, @shared_path, @package_cache)
  Dir.mkdir_p(@shared_path)
end
