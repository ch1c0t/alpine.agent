SOURCE_REPOSITORY = "https://github.com/ch1c0t/" +
  "rust.alpine-runtime-probe.git"
SOURCE_REVISION = "3c4cf6ce6a338262a937b3eb75383a88191ccd97" +
  "1eb7c509c5e024d6495678da"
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
