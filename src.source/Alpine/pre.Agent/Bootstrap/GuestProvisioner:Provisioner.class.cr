@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@run : Alpine::Run

include EnsureSharedMount

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @run : Alpine::Run
)
end

def run : Nil
  Log.info { "Bootstrap stage 2/2: prepare guest shared directory" }
  ensure_shared_mount
end
