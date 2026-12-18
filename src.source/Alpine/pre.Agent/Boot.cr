def boot : Nil
  Log.info { "Waiting for Alpine login prompt" }
  @interaction.wait_for_text("login:", 180.seconds, :third_quadrant)
  Log.info { "Alpine login prompt detected; logging in as root" }
  @interaction.type("root")
  @vm.send_key("ret")
  @interaction.wait_for_text("You can setup the system", 30.seconds, :third_quadrant)
  Log.info { "Alpine guest login completed; the host REPL can start before guest provisioning" }
end

# Provision the guest after the host REPL is available. The console is used
# only to configure networking, mount the persistent package cache, and
# install/start QEMU Guest Agent; all subsequent commands use guest-exec.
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
    unless guest_agent_connected?
      Log.info { "Configuring guest networking and installing QEMU Guest Agent" }
      cache_directory = @package_cache.try(&.guest_directory)
      Alpine::REPL.guest_agent_bootstrap_steps(cache_directory).each do |step|
        command, timeout = step
        Log.info { "Running guest console bootstrap step: #{command}" }
        execute_guest_console_command(command, timeout)

        if cache_directory && command.starts_with?("mount -t 9p ")
          # The host creates this directory before QEMU starts. Listing it from
          # the guest is a functional check that the 9p mount exposes the host
          # share. Avoid parsing /proc/mounts through OCR: small path errors
          # such as "/mt/shared" instead of "/mnt/shared" cause false failures.
          execute_guest_console_command("ls -ld #{cache_directory}", 10.seconds)
        end
      end
      wait_for_guest_agent(30.seconds)
      execute_guest_command("true", 5.seconds)
    end

    if cache = @package_cache
      execute_guest_command(cache.apk_add_command(["font-terminus", "kbd"]), 180.seconds)
    else
      execute_guest_command("apk add font-terminus kbd", 180.seconds)
    end
    execute_guest_command("setfont #{Alpine::REPL.font_path(32)}")

    @bootstrap_mutex.synchronize { @guest_provisioned = true }
    Log.info { "Guest provisioning completed; the 32px Terminus font is active" }
    true
  rescue error
    screen_text = begin
      @interaction.latest_ocr.text.strip
    rescue
      ""
    end
    details = screen_text.empty? ? "" : "\nGuest console: #{screen_text}"
    raise "Guest bootstrap failed: #{error.message}#{details}"
  ensure
    @bootstrap_mutex.synchronize { @bootstrap_running = false }
  end
end

def guest_agent_ready? : Bool
  guest_agent_connected?
rescue
  false
end

def guest_provisioned? : Bool
  @bootstrap_mutex.synchronize { @guest_provisioned }
end

private def execute_guest_console_command(command : String, timeout : Time::Span) : String
  deadline = Time.instant + timeout
  region = XephyrContext::ScreenRegion.from_symbol(:third_quadrant)
  remaining = deadline - Time.instant
  if remaining <= 0.seconds
    raise "Timed out waiting for the guest shell prompt after #{command.inspect}"
  end

  # Match the actual prompt (or a command error), not merely "localhost".
  # The hostname is already present in the echoed command line, so matching
  # that substring can return before the command has finished. A predicate
  # also lets TextRecognition inspect every frame without restarting its
  # timestamp baseline and accidentally skipping the final prompt.
  matcher = ->(text : String) { Alpine::REPL.guest_console_command_complete?(text) }
  state = @interaction.text_recognition.wait_until(
    "guest command completion",
    remaining,
    region,
    matcher
  ) do
    type_guest_console_command(command)
    @vm.send_key("ret")
  end

  remaining = deadline - Time.instant
  if remaining <= 0.seconds
    raise "Timed out waiting for the guest shell prompt after #{command.inspect}"
  end

  result = @interaction.text_recognition.wait_for(state.timestamp, remaining, region)
  if error = result.error
    raise "Guest-console OCR failed after #{command.inspect}: #{error}"
  end

  text = result.text
  if Alpine::REPL.guest_console_command_error?(text)
    raise "Guest console command failed: #{command.inspect}. Last guest-console OCR: #{text}"
  end
  unless Alpine::REPL.guest_console_prompt?(text)
    raise "Guest command completion was detected without a root shell prompt after #{command.inspect}. Last guest-console OCR: #{text}"
  end

  text
end

# Send one character at a time. A single input-send-event batch can
# transition through key-down and key-up states too quickly for the guest
# keyboard driver to observe every character.
private def type_guest_console_command(command : String) : Nil
  command.each_char do |character|
    keycodes = Alpine::REPL.console_keycodes(character)
    send_guest_console_keycodes(keycodes, command)
  end
end

# QMP send-key holds a key (or modifier chord) for the requested duration,
# then releases it asynchronously. Wait beyond that interval before sending
# the next character so the guest sees distinct key presses.
private def send_guest_console_keycodes(keycodes : Array(String), command : String) : Nil
  keys = keycodes.map { |keycode| {"type" => "qcode", "data" => keycode} }
  arguments = JSON.parse({"keys" => keys, "hold-time" => 50}.to_json).as_h
  response = @vm.execute_qmp("send-key", arguments)

  if error = response.as_h["error"]?
    raise "QEMU rejected guest-console input for #{command.inspect} (#{keycodes.inspect}): #{error}"
  end

  sleep 75.milliseconds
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
  output = [result.stdout.strip, result.stderr.strip].reject(&.empty?).join("\n")
  details = output.empty? ? "" : ": #{output}"
  raise "Guest command failed with exit code #{result.exit_code}#{details}"
end
