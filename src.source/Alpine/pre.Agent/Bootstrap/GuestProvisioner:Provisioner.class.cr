@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@package_cache : Alpine::PackageCache?
@cmdd_source : String?

include InstallCMDD

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?,
  @cmdd_source : String? = nil
)
end

def run : Nil
  Log.info { "Bootstrap stage 2/2: install guest tools and set font" }
  package_command = if cache = @package_cache
    cache.apk_add_command(["font-terminus", "kbd"])
  else
    "apk add font-terminus kbd"
  end
  execute_guest_step(package_command, 180.seconds)
  font_command = "setfont #{Alpine::GuestConsole.font_path(24)}"
  execute_guest_step(font_command)
  install_cmdd(@cmdd_source)
end

private def execute_guest_step(
  command : String,
  timeout : Time::Span = 30.seconds
) : Nil
  @run.bootstrap_step(command) { @guest_agent.execute(command, timeout) }
end
