# Compose the production collaborators from the QEMU runtime.
def self.build(
  vm : QEMU::VM,
  interaction : QEMU::Interaction,
  run : Alpine::Run,
  package_cache : Alpine::PackageCache?
) : Alpine::Agent::Bootstrap
  guest_agent = QMPGuestAgent.new(vm, interaction)
  console = Console.new(vm, interaction, run)
  dependencies : Dependencies = {
    run: run,
    console_setup: ConsoleSetupRunner.new(console, run, package_cache),
    guest_agent: guest_agent,
    provisioner: GuestProvisioner.new(guest_agent, run, package_cache),
  }
  Alpine::Agent::Bootstrap.new(dependencies)
end

# Run one bootstrap attempt. Failed attempts may be retried; concurrent or
# already-successful attempts are ignored.
def call : Bool
  return false unless start?

  begin
    @dependencies[:run].bootstrap_started
    perform
    succeed
  rescue error
    handle_failure(error)
  end
end

# Execute one bootstrap attempt using the collaborators supplied at construction.
private def perform : Nil
  dependencies = @dependencies
  run = dependencies[:run]
  guest_agent = dependencies[:guest_agent]

  if guest_agent.connected?
    Log.info { "QEMU Guest Agent is already connected; skipping console bootstrap" }
  else
    dependencies[:console_setup].run

    run.bootstrap_step("wait for QEMU Guest Agent") do
      guest_agent.wait_until_connected(30.seconds)
    end
    run.bootstrap_step("verify QEMU Guest Agent command execution") do
      guest_agent.execute("true", 5.seconds)
    end
  end

  dependencies[:provisioner].run
end

# Claim the lifecycle so concurrent calls cannot start a second attempt.
private def start? : Bool
  @mutex.synchronize do
    if @state == State::Running || @state == State::Succeeded
      false
    else
      @state = State::Running
      true
    end
  end
end

# Persist success before exposing the terminal state.
private def succeed : Bool
  @dependencies[:run].bootstrap_succeeded
  @mutex.synchronize { @state = State::Succeeded }
  Log.info { "Guest provisioning completed; the 32px Terminus font is active" }
  true
end

# Preserve the original failure while recording the most useful console context.
private def handle_failure(error : Exception)
  @mutex.synchronize { @state = State::Failed }
  message = failure_message(error)
  @dependencies[:run].bootstrap_failed(message)
  raise Exception.new(message)
end

private def failure_message(error : Exception) : String
  "Guest bootstrap failed: #{error.message}#{guest_console_details}"
end

private def guest_console_details : String
  screen_text = begin
    @dependencies[:console_setup].latest_ocr_text.strip
  rescue
    ""
  end
  screen_text.empty? ? "" : "\nGuest console: #{screen_text}"
end
