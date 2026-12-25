SOURCE_REPOSITORY = "https://github.com/ch1c0t/" +
  "rust.alpine-runtime-probe.git"
SOURCE_REVISION = "240415d4a10a7996fb5dd70cc894beb8ae86a2a1" +
  "ca42a15c5d33906f9c7204b8"
@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@checkout_path : String
@directory : String
@guest_directory : String
@source_directory : String
getter log_path : String
getter binary_path : String
include PrepareSource
include StageSource
include ExecuteBuild
include Output
def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  shared_path : String,
  source_path : String? = nil
)
  @local_source = !source_path.nil?
  @checkout_path = source_path || File.join(
    Alpine::Run.state_directory, "sources", "runtime-probe"
  )
  @directory = File.join(
    shared_path, "alpine", "runtime-probe", @run.id
  )
  @guest_directory = File.join(
    "/mnt/shared", "alpine", "runtime-probe", @run.id
  )
  @source_directory = File.join(@directory, "source")
  @log_path = File.join(@directory, "install.log")
  @binary_path = File.join(@directory, "alpine-runtime-probe")
end
