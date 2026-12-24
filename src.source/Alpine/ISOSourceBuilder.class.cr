SOURCE_REPOSITORY =
  "https://github.com/ch1c0t/alpine.iso.git"
SOURCE_BRANCH = "main"

@checkout_path : String
@staged_path : String

include Commands
include Checkout
include Compile

def initialize(shared_path : String)
  state = Alpine::Run.state_directory
  @checkout_path = File.join(state, "sources", "alpine.iso")
  shared = File.expand_path(shared_path)
  @staged_path = File.join(
    shared, "alpine.iso", "bin", "alpine.iso"
  )
end

def update(&on_output : String ->) : String
  Dir.mkdir_p(File.dirname(@checkout_path))
  yield("Refreshing alpine.iso main branch on the host...\n")
  checkout(&on_output)
  revision = capture_command("git", ["rev-parse", "HEAD"])
  compile(revision, &on_output)
  revision
end
