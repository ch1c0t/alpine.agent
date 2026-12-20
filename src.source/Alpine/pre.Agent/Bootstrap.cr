# Guest bootstrap has one handoff point:
# 1. Use the interactive console to install and start QEMU Guest Agent.
# 2. Use QEMU Guest Agent for all remaining provisioning.
def bootstrap : Bool
  should_bootstrap = @bootstrap_mutex.synchronize do
    if @bootstrap_running || @guest_provisioned
      false
    else
      @bootstrap_running = true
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

    @bootstrap_mutex.synchronize { @guest_provisioned = true }
    @run.bootstrap_succeeded
    Log.info { "Guest provisioning completed; the 32px Terminus font is active" }
    true
  rescue error
    screen_text = begin
      @interaction.latest_ocr.text.strip
    rescue
      ""
    end
    details = screen_text.empty? ? "" : "\nGuest console: #{screen_text}"
    message = "Guest bootstrap failed: #{error.message}#{details}"
    @run.bootstrap_failed(message)
    raise message
  ensure
    @bootstrap_mutex.synchronize { @bootstrap_running = false }
  end
end

def guest_provisioned? : Bool
  @bootstrap_mutex.synchronize { @guest_provisioned }
end

# Stage 1: the guest console is the only available transport until QGA starts.
private def bootstrap_guest_agent : Nil
  Log.info { "Bootstrap stage 1/2: configure networking and start QEMU Guest Agent through the console" }
  cache_directory = @package_cache.try(&.guest_directory)

  Alpine::GuestAgentBootstrapPlan.console_steps(cache_directory).each do |step|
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
  @run.bootstrap_step(command) { execute_guest_console_command(command, timeout) }
end

private def execute_bootstrap_guest_step(command : String, timeout : Time::Span = 30.seconds) : Nil
  @run.bootstrap_step(command) { execute_guest_command(command, timeout) }
end
