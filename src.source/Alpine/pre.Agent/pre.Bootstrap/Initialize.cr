# Explicit collaborator injection keeps the lifecycle independently testable.
def initialize(
  @run : Alpine::Run,
  @console_setup : ConsoleSetup,
  @guest_agent : GuestAgent,
  @provisioner : Provisioner
)
  @mutex = Mutex.new
  @state = State::Pending
end
