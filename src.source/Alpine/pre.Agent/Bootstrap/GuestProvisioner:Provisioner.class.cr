@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@package_cache : Alpine::PackageCache?

include EnsureSharedMount

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?
)
end

def run : Nil
  Log.info { "Bootstrap stage 2/2: install guest tools and set font" }
  ensure_shared_mount
  package_command = if cache = @package_cache
    cache.apk_add_command(["font-terminus", "kbd"])
  else
    "apk add font-terminus kbd"
  end
  ensure_command = "apk info -e font-terminus >/dev/null && "
  ensure_command += "apk info -e kbd >/dev/null || #{package_command}"
  execute_guest_step(ensure_command, 180.seconds)
  height = Alpine::GuestConsole::DEFAULT_FONT_HEIGHT
  font_command = "setfont #{Alpine::GuestConsole.font_path(height)}"
  execute_guest_step(font_command)
end

private def execute_guest_step(
  command : String,
  timeout : Time::Span = 30.seconds
) : Nil
  @run.bootstrap_step(command) { @guest_agent.execute(command, timeout) }
end
