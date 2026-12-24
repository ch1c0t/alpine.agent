@binary : Alpine::Binary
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

def initialize(
  @binary : Alpine::Binary,
  shared_path : String,
  source_path : String? = nil
)
  @refresh_checkout = source_path.nil?
  @checkout_path = source_path ? File.expand_path(source_path) :
    File.join(Alpine::Run.state_directory, "sources", @binary.name)
  @staged_path = File.join(
    File.expand_path(shared_path), "alpine", "bin", "sources",
    @binary.name
  )
end

def update(&on_output : String ->) : String
  prepare_source(&on_output)
  revision = current_revision
  stage_source(revision, &on_output)
  revision
end
