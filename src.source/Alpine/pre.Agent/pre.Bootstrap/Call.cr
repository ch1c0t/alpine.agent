include Claim
include Success
include Failure

def call : Bool
  return false unless start?

  begin
    @run.bootstrap_started
    perform
    succeed
  rescue error
    handle_failure(error)
  end
end
