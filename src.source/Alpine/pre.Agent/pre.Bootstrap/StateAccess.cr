def state : State
  @mutex.synchronize { @state }
end

def provisioned? : Bool
  state == State::Succeeded
end

def guest_agent_ready? : Bool
  @guest_agent.connected?
rescue
  false
end
