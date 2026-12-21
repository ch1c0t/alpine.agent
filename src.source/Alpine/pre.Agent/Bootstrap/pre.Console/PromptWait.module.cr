private def wait_for_prompt(
  command : String,
  timeout : Time::Span
) : String
  deadline = Time.instant + timeout
  region = XephyrContext::ScreenRegion.from_symbol(:third_quadrant)
  remaining = deadline - Time.instant
  remaining += Alpine::GuestConsole.input_timeout(command)
  if remaining <= 0.seconds
    message = "Timed out waiting for the guest shell prompt after "
    raise message + command.inspect
  end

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
    remaining, region, matcher
  ) do
    type_command(command)
    @vm.send_key("ret")
  end
  text = matched_text
  unless text
    message = "Guest-console wait returned without retaining the "
    raise message + "matched prompt"
  end
  text
end
