def initialize(
  vm : QEMU::VM,
  interaction : QEMU::Interaction,
  @run : Alpine::Run,
  package_cache : Alpine::PackageCache?
)
  guest_agent = QMPGuestAgent.new(vm, interaction)
  console = Console.new(vm, interaction, @run)
  @console_setup = ConsoleSetupRunner.new(
    console, @run, package_cache
  )
  @guest_agent = guest_agent
  @provisioner = GuestProvisioner.new(
    guest_agent, @run, package_cache
  )
  initialize_state
end

def initialize(
  @run : Alpine::Run,
  @console_setup : ConsoleSetup,
  @guest_agent : GuestAgent,
  @provisioner : Provisioner
)
  initialize_state
end

private def initialize_state : Nil
  @mutex = Mutex.new
  @state = State::Pending
end
