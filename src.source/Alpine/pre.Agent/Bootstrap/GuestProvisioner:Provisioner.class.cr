@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run
@package_cache : Alpine::PackageCache?

include EnsureSharedMount
include ConsoleFont

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?
)
end

def run : Nil
  Log.info { "Bootstrap stage 2/2: prepare guest console" }
  ensure_shared_mount
  ensure_console_font
end
