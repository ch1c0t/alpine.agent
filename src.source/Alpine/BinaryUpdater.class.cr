@guest_agent : Alpine::Agent::Bootstrap::GuestAgent
@package_cache : Alpine::PackageCache?
@shared_path : String
@signing_key : AgentSigningKey?
@file_writer : GuestFileWriter?
include Update
include StagedBinary
include SigningTransfer
include Finalize

def initialize(
  @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  @package_cache : Alpine::PackageCache?,
  @shared_path : String,
  @signing_key : AgentSigningKey? = nil,
  @file_writer : GuestFileWriter? = nil
)
end
