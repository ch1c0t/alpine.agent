# Run one bootstrap attempt. Failed attempts may be retried; concurrent or
# already-successful attempts are ignored.
def call : Bool
  return false unless start?

  begin
    @run.bootstrap_started
    perform
    succeed
  rescue error
    handle_failure(error)
  end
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
  @run.bootstrap_succeeded
  @mutex.synchronize { @state = State::Succeeded }
  Log.info { "Guest provisioning completed; the 24px Terminus font is active" }
  true
end

# Preserve the original failure while recording the most useful console context.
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
  screen_text = begin
    @console_setup.latest_ocr_text.strip
  rescue
    ""
  end
  screen_text.empty? ? "" : "\nGuest console: #{screen_text}"
end
