@vm : QEMU::VM
@interaction : QEMU::Interaction
@run : Alpine::Run
@package_cache : Alpine::PackageCache?
@console : Console
@mutex : Mutex
@running : Bool
@provisioned : Bool

def initialize(
  @vm : QEMU::VM,
  @interaction : QEMU::Interaction,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?
)
  @console = Console.new(@vm, @interaction, @run)
  @mutex = Mutex.new
  @running = false
  @provisioned = false
end

# Own the lifecycle of a bootstrap attempt, including its persisted outcome.
def bootstrap : Bool
  should_bootstrap = @mutex.synchronize do
    if @running || @provisioned
      false
    else
      @running = true
      true
    end
  end
  return false unless should_bootstrap

  begin
    @run.bootstrap_started
    if guest_agent_connected?
      Log.info { "QEMU Guest Agent is already connected; skipping console bootstrap" }
    else
      bootstrap_guest_agent
    end

    provision_guest

    @mutex.synchronize { @provisioned = true }
    @run.bootstrap_succeeded
    Log.info { "Guest provisioning completed; the 32px Terminus font is active" }
    true
  rescue error
    screen_text = begin
      @interaction.latest_ocr.text.strip
    rescue
      ""
    end
    details = screen_text.empty? ? "" : "\\nGuest console: #{screen_text}"
    message = "Guest bootstrap failed: #{error.message}#{details}"
    @run.bootstrap_failed(message)
    raise message
  ensure
    @mutex.synchronize { @running = false }
  end
end

def provisioned? : Bool
  @mutex.synchronize { @provisioned }
end

def guest_agent_ready? : Bool
  guest_agent_connected?
rescue
  false
end

# Stage 1: the guest console is the only available transport until QGA starts.
private def bootstrap_guest_agent : Nil
  Log.info { "Bootstrap stage 1/2: configure networking and start QEMU Guest Agent through the console" }
  cache_directory = @package_cache.try(&.guest_directory)

  Plan.console_steps(cache_directory).each do |step|
    Log.info { "Running guest-console bootstrap step: #{step[:command]}" }
    execute_bootstrap_console_step(step[:command], step[:timeout])
    verify_guest_package_cache(cache_directory) if step[:verify_shared_cache] && cache_directory
  end

  @run.bootstrap_step("wait for QEMU Guest Agent") { wait_for_guest_agent(30.seconds) }
  @run.bootstrap_step("verify QEMU Guest Agent command execution") do
    execute_guest_command("true", 5.seconds)
  end
end

# Stage 2: after the handoff, use QGA rather than simulated keyboard input.
private def provision_guest : Nil
  Log.info { "Bootstrap stage 2/2: install guest console tools and configure the font through QEMU Guest Agent" }
  package_command = if cache = @package_cache
    cache.apk_add_command(["font-terminus", "kbd"])
  else
    "apk add font-terminus kbd"
  end
  execute_bootstrap_guest_step(package_command, 180.seconds)
  execute_bootstrap_guest_step("setfont #{Alpine::GuestConsole.font_path(32)}")
end

private def verify_guest_package_cache(cache_directory : String) : Nil
  command = "ls -ld #{cache_directory}"
  Log.info { "Verifying that the guest can access the shared APK cache: #{cache_directory}" }
  execute_bootstrap_console_step(command, 30.seconds)
end

private def execute_bootstrap_console_step(command : String, timeout : Time::Span) : Nil
  @run.bootstrap_step(command) { @console.execute(command, timeout) }
end

private def execute_bootstrap_guest_step(command : String, timeout : Time::Span = 30.seconds) : Nil
  @run.bootstrap_step(command) { execute_guest_command(command, timeout) }
end

private def guest_agent_connected? : Bool
  response = @vm.execute_qmp("query-chardev")
  chardevs = response.as_h["return"]?.try(&.as_a) || [] of JSON::Any
  chardevs.any? do |chardev|
    info = chardev.as_h
    label = info["label"]?.try(&.as_s)
    frontend_open = info["frontend-open"]?.try(&.as_bool)
    label == "qga0" && frontend_open == true
  end
end

private def wait_for_guest_agent(timeout : Time::Span) : Nil
  deadline = Time.instant + timeout
  last_error = nil.as(String?)
  loop do
    begin
      return if guest_agent_connected?
    rescue error
      last_error = error.message
    end
    if Time.instant >= deadline
      detail = last_error ? ": #{last_error}" : ""
      raise "Timed out waiting for the QEMU Guest Agent to connect#{detail}"
    end
    sleep 250.milliseconds
  end
end

private def execute_guest_command(command : String, timeout : Time::Span = 30.seconds) : QEMU::CommandResult
  result = @interaction.execute(command, timeout)
  return result if result.success?
  output = [result.stdout.strip, result.stderr.strip].reject(&.empty?).join("\\n")
  details = output.empty? ? "" : ": #{output}"
  raise "Guest command failed with exit code #{result.exit_code}#{details}"
end
