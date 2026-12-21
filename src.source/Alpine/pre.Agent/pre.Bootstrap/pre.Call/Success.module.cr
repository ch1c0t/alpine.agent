private def succeed : Bool
  @run.bootstrap_succeeded
  @mutex.synchronize { @state = State::Succeeded }
  Log.info { "Guest provisioning completed (24px font)" }
  true
end
