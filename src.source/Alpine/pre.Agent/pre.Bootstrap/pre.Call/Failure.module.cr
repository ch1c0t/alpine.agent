private def handle_failure(error : Exception)
  @mutex.synchronize { @state = State::Failed }
  message = failure_message(error)
  @run.bootstrap_failed(message)
  raise Exception.new(message)
end

private def failure_message(error : Exception) : String
  "Guest bootstrap failed: #{error.message}#{guest_console_details}"
end

private def guest_console_details : String
  screen_text = @console_setup.latest_ocr_text.strip
  screen_text.empty? ? "" : "\nGuest console: #{screen_text}"
rescue
  ""
end
