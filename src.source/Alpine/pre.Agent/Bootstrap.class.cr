enum State
  Pending
  Running
  Succeeded
  Failed
end

alias ConsoleSetup = Contracts::ConsoleSetup
alias GuestAgent = Contracts::GuestAgent
alias Provisioner = Contracts::Provisioner

@run : Alpine::Run
@console_setup : ConsoleSetup
@guest_agent : GuestAgent
@provisioner : Provisioner
@mutex : Mutex
@state : State

include Call
include Construction
include Execution
include StateAccess
