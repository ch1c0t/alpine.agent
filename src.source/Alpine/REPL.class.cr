FOCUS_ENV = "ALPINE_AGENT_REPL_FOCUS"

@definition : TmuxREPL::Definition
@started = false
@stopped = false

extend Focus
include Commands
include Lifecycle
