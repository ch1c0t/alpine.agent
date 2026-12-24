
SOURCE_REPOSITORY =
  "https://github.com/ch1c0t/alpine.iso.git"
SOURCE_BRANCH = "main"

@checkout_path : String
@staged_path : String
@refresh_checkout : Bool

include Commands
include Checkout
include PrepareSource
include Revision
include SourceFiles
include Stage
include CopySource
include ValidateSource

def initialize(shared_path : String, source_path : String? = nil)
  @refresh_checkout = source_path.nil?
  @checkout_path = if source_path
    File.expand_path(source_path)
  else
    File.join(
      Alpine::Run.state_directory, "sources", "alpine.iso"
    )
  end
  @staged_path = File.join(
    File.expand_path(shared_path), "alpine.iso", "sources"
  )
end

def update(&on_output : String ->) : String
  prepare_source(&on_output)
  revision = current_revision
  stage_source(revision, &on_output)
  revision
end
