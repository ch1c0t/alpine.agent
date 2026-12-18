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
# only to install and start QEMU Guest Agent; all subsequent commands use the
# structured guest-exec protocol.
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
      Alpine::REPL.guest_agent_bootstrap_steps.each do |step|
        command, timeout = step
        Log.info { "Running guest console bootstrap step: #{command}" }
        execute_guest_console_command(command, timeout)
      end
      wait_for_guest_agent(30.seconds)
      execute_guest_command("true", 5.seconds)
    end

    execute_guest_command("apk add font-terminus kbd", 180.seconds)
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

private def execute_guest_console_command(command : String, timeout : Time::Span) : Nil
  deadline = Time.instant + timeout
  region = XephyrContext::ScreenRegion.from_symbol(:third_quadrant)
  triggered = false
  last_text = ""

  loop do
    remaining = deadline - Time.instant
    if remaining <= 0.seconds
      raise "Timed out waiting for the guest shell prompt after #{command.inspect}. Last guest-console OCR: #{last_text}"
    end

    # wait_until sets the OCR region before yielding. An empty expected string
    # means "return the next fresh OCR result", allowing the caller to apply
    # its own prompt predicate to every frame in the guest-console region.
    state = if triggered
      @interaction.text_recognition.wait_until("", remaining, region)
    else
      @interaction.text_recognition.wait_until("", remaining, region) do
        @interaction.type(command)
        @vm.send_key("ret")
        triggered = true
      end
    end

    remaining = deadline - Time.instant
    if remaining <= 0.seconds
      raise "Timed out waiting for the guest shell prompt after #{command.inspect}. Last guest-console OCR: #{last_text}"
    end

    result = @interaction.text_recognition.wait_for(state.timestamp, remaining, region)
    if error = result.error
      raise "Guest-console OCR failed after #{command.inspect}: #{error}"
    end

    last_text = result.text
    return if Alpine::REPL.guest_console_prompt?(last_text)
  end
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
