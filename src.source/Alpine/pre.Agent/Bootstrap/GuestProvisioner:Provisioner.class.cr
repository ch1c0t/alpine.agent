@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@package_cache : Alpine::PackageCache?

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?
)
end

# Stage 2: after the handoff, use QGA rather than simulated keyboard input.
def run : Nil
  Log.info { "Bootstrap stage 2/2: install guest console tools and configure the font through QEMU Guest Agent" }

  package_command = if cache = @package_cache
    cache.apk_add_command(["font-terminus", "kbd"])
  else
    "apk add font-terminus kbd"
  end
  execute_guest_step(package_command, 180.seconds)

  font_command = "setfont #{Alpine::GuestConsole.font_path(32)}"
  execute_guest_step(font_command)
end

private def execute_guest_step(command : String, timeout : Time::Span = 30.seconds) : Nil
  @run.bootstrap_step(command) { @guest_agent.execute(command, timeout) }
end
