# Production wiring keeps the Agent constructor small.
def initialize(
  vm : QEMU::VM,
  interaction : QEMU::Interaction,
  @run : Alpine::Run,
  package_cache : Alpine::PackageCache?
)
  guest_agent = QMPGuestAgent.new(vm, interaction)
  console = Console.new(vm, interaction, @run)

  @console_setup = ConsoleSetupRunner.new(console, @run, package_cache)
  @guest_agent = guest_agent
  @provisioner = GuestProvisioner.new(guest_agent, @run, package_cache)
  @mutex = Mutex.new
  @state = State::Pending
end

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
