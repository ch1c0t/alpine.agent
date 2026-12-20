def initialize(@dependencies : Dependencies)
  @mutex = Mutex.new
  @state = State::Pending
end
