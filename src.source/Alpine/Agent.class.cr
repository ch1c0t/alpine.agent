ISO_ENV = "ALPINE_AGENT_ISO"
DEFAULT_ISO_FILENAME = "alpine-virt-3.25.1-x86_64.iso"

def self.default_iso_path(home : String = ENV.fetch("HOME")) : String
  File.expand_path(File.join(home, "Downloads", "ISOs", DEFAULT_ISO_FILENAME))
end

# Select an explicit ISO when configured. An invalid explicit path is an error
# rather than a reason to silently boot a disk image instead.
def self.iso_path(override : String? = ENV[ISO_ENV]?, home : String = ENV.fetch("HOME")) : String?
  if configured_path = override
    configured_path = configured_path.strip
    raise ArgumentError.new("#{ISO_ENV} is set but empty") if configured_path.empty?

    path = File.expand_path(configured_path)
    unless File.file?(path) && File.size(path) > 0
      raise ArgumentError.new("#{ISO_ENV} must point to an existing, non-empty ISO file: #{path}")
    end

    path
  else
    path = default_iso_path(home)
    File.file?(path) && File.size(path) > 0 ? path : nil
  end
end

@vm : QEMU::VM
@interaction : QEMU::Interaction
@package_cache : Alpine::PackageCache?
@bootstrapper : Bootstrap

getter vm : QEMU::VM
getter interaction : QEMU::Interaction
getter run : Alpine::Run

# Keep the public Agent API small; Bootstrap owns provisioning state and behavior.
def bootstrap : Bool
  @bootstrapper.bootstrap
end

def guest_provisioned? : Bool
  @bootstrapper.provisioned?
end

def guest_agent_ready? : Bool
  @bootstrapper.guest_agent_ready?
end

include Initialize
include Boot
include Terminate
