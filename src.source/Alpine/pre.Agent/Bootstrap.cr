# Provision the guest after the host REPL is available. Console access is
# limited to initial networking, the shared cache mount, and QGA installation.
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
    unless guest_agent_connected?
      Log.info { "Configuring guest networking and installing QEMU Guest Agent" }
      cache_directory = @package_cache.try(&.guest_directory)

      Alpine::REPL.guest_agent_bootstrap_steps(cache_directory).each do |step|
        command, timeout = step
        Log.info { "Running guest console bootstrap step: #{command}" }
        execute_bootstrap_console_step(command, timeout)

        if cache_directory && command.starts_with?("mount -t 9p ")
          verify_command = "ls -ld #{cache_directory}"
          Log.info { "Verifying that the guest can access the shared APK cache: #{cache_directory}" }
          execute_bootstrap_console_step(verify_command, 30.seconds)
        end
      end

      @run.record_bootstrap_step("wait for QEMU Guest Agent", "started")
      begin
        wait_for_guest_agent(30.seconds)
        @run.record_bootstrap_step("wait for QEMU Guest Agent", "succeeded")
      rescue error
        @run.record_bootstrap_step("wait for QEMU Guest Agent", "failed", error.message)
        raise error
      end

      execute_bootstrap_guest_step("true", 5.seconds)
    end

    package_command = if cache = @package_cache
      cache.apk_add_command(["font-terminus", "kbd"])
    else
      "apk add font-terminus kbd"
    end
    execute_bootstrap_guest_step(package_command, 180.seconds)
    execute_bootstrap_guest_step("setfont #{Alpine::REPL.font_path(32)}")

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

private def execute_bootstrap_console_step(command : String, timeout : Time::Span) : Nil
  @run.record_bootstrap_step(command, "started")
  execute_guest_console_command(command, timeout)
  @run.record_bootstrap_step(command, "succeeded")
rescue error
  @run.record_bootstrap_step(command, "failed", error.message)
  raise error
end

private def execute_bootstrap_guest_step(command : String, timeout : Time::Span = 30.seconds) : Nil
  @run.record_bootstrap_step(command, "started")
  execute_guest_command(command, timeout)
  @run.record_bootstrap_step(command, "succeeded")
rescue error
  @run.record_bootstrap_step(command, "failed", error.message)
  raise error
end
