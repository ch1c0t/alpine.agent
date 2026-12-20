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

@run : Alpine::Run
@console_setup : ConsoleSetup
@guest_agent : GuestAgent
@provisioner : Provisioner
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
  @guest_agent.connected?
rescue
  false
end

private def perform : Nil
  if @guest_agent.connected?
    Log.info { "QEMU Guest Agent is already connected; skipping console bootstrap" }
  else
    @console_setup.run

    @run.bootstrap_step("wait for QEMU Guest Agent") do
      @guest_agent.wait_until_connected(30.seconds)
    end
    @run.bootstrap_step("verify QEMU Guest Agent command execution") do
      @guest_agent.execute("true", 5.seconds)
    end
  end

  @provisioner.run

end
