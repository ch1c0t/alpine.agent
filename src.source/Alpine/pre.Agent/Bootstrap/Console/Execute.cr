def execute(command : String, timeout : Time::Span) : String
  text = wait_for_prompt(command, timeout)
  @run.record_guest_console_ocr(command, text)
  output = Alpine::GuestConsole.command_output(text)
  if Alpine::GuestConsole.command_error?(output)
    message = "Guest console command failed: #{command.inspect}. "
    message += "Command output: #{output}. "
    raise message + "Last guest-console OCR: #{text}"
  end
  text
end
