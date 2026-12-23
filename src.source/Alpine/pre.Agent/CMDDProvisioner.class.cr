@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@package_cache : Alpine::PackageCache?
@shared_path : String
@binary_builder : Alpine::BinaryBuilder
@installed = false

include CMDDPreparation
include CMDDCommand
include Execute

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?,
  @shared_path : String
)
  @binary_builder = Alpine::BinaryBuilder.new(
    Alpine::CMDD::BINARY, @package_cache
  )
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
