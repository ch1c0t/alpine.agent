enum State
  Pending
  Running
  Succeeded
  Failed
end

# The collaborators expose the three parts of bootstrap without coupling the
# coordinator to QMP, OCR, or APK command details.
abstract class ConsoleSetup
  abstract def run : Nil
  abstract def latest_ocr_text : String
end

abstract class GuestAgent
  abstract def connected? : Bool
  abstract def wait_until_connected(timeout : Time::Span) : Nil
  abstract def execute(command : String, timeout : Time::Span = 30.seconds) : Nil
end

abstract class Provisioner
  abstract def run : Nil
end

alias Dependencies = NamedTuple(
  run: Alpine::Run,
  console_setup: ConsoleSetup,
  guest_agent: GuestAgent,
  provisioner: Provisioner
)

@dependencies : Dependencies
@mutex : Mutex
@state : State

include Call
include Initialize

def state : State
  @mutex.synchronize { @state }
end

def provisioned? : Bool
  state == State::Succeeded
end

def guest_agent_ready? : Bool
  @dependencies[:guest_agent].connected?
rescue
  false
end
