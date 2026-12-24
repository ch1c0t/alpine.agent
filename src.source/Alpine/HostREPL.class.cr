SESSION = "alpine-host"
FOCUS_ENV = "ALPINE_AGENT_REPL_FOCUS"

@shared_path : String
@definition : TmuxREPL::Definition
@started = false
@stopped = false

include Commands
include Lifecycle

def self.shared_path : String
  File.exists?("./shared") ? "./shared/" :
    "#{ENV["HOME"]}/shared/"
end

def initialize
  @shared_path = self.class.shared_path
  @definition = TmuxREPL.define(SESSION) do |repl|
    register_commands(repl)
  end
end
