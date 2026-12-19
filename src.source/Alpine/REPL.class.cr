FOCUS_ENV = "ALPINE_AGENT_REPL_FOCUS"
FONT_HEIGHTS = [12, 14, 16, 18, 20, 22, 24, 28, 32] of Int32

@definition : TmuxREPL::Definition
@started = false
@stopped = false

extend Font
extend Bootstrap
extend Console
extend Focus
include Commands
include Lifecycle
