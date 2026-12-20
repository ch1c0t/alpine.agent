enum State
  Pending
  Running
  Succeeded
  Failed
end

# The collaborators expose the three parts of bootstrap without coupling the
# coordinator to QMP, OCR, or APK command details.
abstract class ConsoleSetup
  abstract def run : Nil
  abstract def latest_ocr_text : String
end

abstract class GuestAgent
  abstract def connected? : Bool
  abstract def wait_until_connected(timeout : Time::Span) : Nil
  abstract def execute(command : String, timeout : Time::Span = 30.seconds) : Nil
end

abstract class Provisioner
  abstract def run : Nil
end

@run : Alpine::Run
@console_setup : ConsoleSetup
@guest_agent : GuestAgent
@provisioner : Provisioner
@mutex : Mutex
@state : State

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
  initialize_state
end

# Explicit collaborator injection keeps the lifecycle independently testable.
def initialize(
  @run : Alpine::Run,
  @console_setup : ConsoleSetup,
  @guest_agent : GuestAgent,
  @provisioner : Provisioner
)
  initialize_state
end

# Run one bootstrap attempt. Failed attempts may be retried; concurrent or
# already-successful attempts are ignored.
def bootstrap : Bool
  started = @mutex.synchronize do
    if @state == State::Running || @state == State::Succeeded
      false
    else
      @state = State::Running
      true
    end
  end
  return false unless started

  begin
    @run.bootstrap_started
    perform
    @run.bootstrap_succeeded
    @mutex.synchronize { @state = State::Succeeded }
    Log.info { "Guest provisioning completed; the 32px Terminus font is active" }
    true
  rescue error
    @mutex.synchronize { @state = State::Failed }

    screen_text = begin
      @console_setup.latest_ocr_text.strip
    rescue
      ""
    end
    details = screen_text.empty? ? "" : "\nGuest console: #{screen_text}"
    message = "Guest bootstrap failed: #{error.message}#{details}"
    @run.bootstrap_failed(message)
    raise message
  end
end

def state : State
  @mutex.synchronize { @state }
end

def provisioned? : Bool
  state == State::Succeeded
end

def guest_agent_ready? : Bool
  @guest_agent.connected?
rescue
  false
end

private def initialize_state : Nil
  @mutex = Mutex.new
  @state = State::Pending
end

private def perform : Nil
  if @guest_agent.connected?
    Log.info { "QEMU Guest Agent is already connected; skipping console bootstrap" }
  else
    @console_setup.run

    @run.bootstrap_step("wait for QEMU Guest Agent") do
      @guest_agent.wait_until_connected(30.seconds)
    end
    @run.bootstrap_step("verify QEMU Guest Agent command execution") do
      @guest_agent.execute("true", 5.seconds)
    end
  end

  @provisioner.run
end
