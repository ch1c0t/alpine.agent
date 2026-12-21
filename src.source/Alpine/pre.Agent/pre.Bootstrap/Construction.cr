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
    guest_agent, @run, package_cache, vm.shared_path
  )
  @mutex = Mutex.new
  @state = State::Pending
end

def initialize(
  @run : Alpine::Run,
  @console_setup : ConsoleSetup,
  @guest_agent : GuestAgent,
  @provisioner : Provisioner
)
  @mutex = Mutex.new
  @state = State::Pending
end
