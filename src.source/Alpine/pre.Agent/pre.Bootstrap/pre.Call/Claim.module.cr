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
