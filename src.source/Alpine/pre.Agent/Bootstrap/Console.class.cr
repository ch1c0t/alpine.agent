@vm : QEMU::VM
@interaction : QEMU::Interaction
@run : Alpine::Run

def initialize(@vm : QEMU::VM, @interaction : QEMU::Interaction, @run : Alpine::Run)
end

def execute(command : String, timeout : Time::Span) : String
  deadline = Time.instant + timeout
  region = XephyrContext::ScreenRegion.from_symbol(:third_quadrant)
  # wait_until counts the trigger duration. Reserve typing time separately so
  # one QMP round-trip per character does not consume the command's wait budget.
  remaining = deadline - Time.instant + Alpine::GuestConsole.input_timeout(command)
  if remaining <= 0.seconds
    raise "Timed out waiting for the guest shell prompt after #{command.inspect}"
  end

  # Keep the exact OCR frame whose text satisfied the root-prompt predicate.
  matched_text : String? = nil
  matcher = ->(recognized_text : String) {
    if Alpine::GuestConsole.prompt?(recognized_text)
      matched_text = recognized_text
      true
    else
      false
    end
  }

  @interaction.text_recognition.wait_until(
    "guest root shell prompt after #{command.inspect}",
    remaining,
    region,
    matcher
  ) do
    type_command(command)
    @vm.send_key("ret")
  end

  unless matched_text
    raise "Guest-console wait returned without retaining the matched prompt after #{command.inspect}"
  end
  text = matched_text.not_nil!
  @run.record_guest_console_ocr(command, text)

  command_output = Alpine::GuestConsole.command_output(text)
  if Alpine::GuestConsole.command_error?(command_output)
    raise "Guest console command failed: #{command.inspect}. Command output: #{command_output}. Last guest-console OCR: #{text}"
  end
  text
end

def latest_ocr_text : String
  @interaction.latest_ocr.text.strip
end

# Send one character at a time so the guest keyboard driver sees distinct key-down and key-up transitions.
private def type_command(command : String) : Nil
  command.each_char do |character|
    keycodes = Alpine::GuestConsole.keycodes(character)
    send_keycodes(keycodes, command)
  end
end

# QMP send-key releases a key asynchronously; wait beyond its hold interval before sending the next character.
private def send_keycodes(keycodes : Array(String), command : String) : Nil
  keys = keycodes.map { |keycode| {"type" => "qcode", "data" => keycode} }
  arguments = JSON.parse({"keys" => keys, "hold-time" => 50}.to_json).as_h
  response = @vm.execute_qmp("send-key", arguments)

  if error = response.as_h["error"]?
    raise "QEMU rejected guest-console input for #{command.inspect} (#{keycodes.inspect}): #{error}"
  end
  sleep 75.milliseconds
end
