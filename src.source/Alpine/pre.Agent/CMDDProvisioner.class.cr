@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@package_cache : Alpine::PackageCache?
@shared_path : String
@apk_installer : APKInstaller
@installed = false

include CMDDPreparation
include CMDDCommand
include Execute

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?,
  @shared_path : String,
  apk_installer : APKInstaller? = nil
)
  @apk_installer = apk_installer ||
    APKInstaller.new(@guest_agent, @run, @shared_path, @package_cache)
end

def install : Nil
  return if @installed
  prepare_cmdd
  @installed = true
end

def run(commands_file : String) : Nil
  raise "cmdd is not installed" unless @installed
  execute_commands(commands_file)
end
