SOURCE_REPOSITORY =
  "https://github.com/ch1c0t/alpine.iso.git"
SOURCE_BRANCH = "main"

@checkout_path : String
@staged_path : String
@refresh_checkout : Bool

include Commands
include Checkout
include Compile
include PrepareSource
include Revision
include ValidateSource

def initialize(shared_path : String, source_path : String? = nil)
  state = Alpine::Run.state_directory
  @refresh_checkout = source_path.nil?
  @checkout_path = source_path ?
    File.expand_path(source_path) :
    File.join(state, "sources", "alpine.iso")
  shared = File.expand_path(shared_path)
  @staged_path = File.join(
    shared, "alpine.iso", "bin", "alpine.iso"
  )
end

def update(&on_output : String ->) : String
  prepare_source(&on_output)
  revision = current_revision
  compile(revision, &on_output)
  revision
end
