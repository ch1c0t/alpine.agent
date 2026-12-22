ISO_ENV = "ALPINE_AGENT_ISO"
DEFAULT_ISO_FILENAME = "alpine-virt-3.25.1-x86_64.iso"

@vm : QEMU::VM
@interaction : QEMU::Interaction
@package_cache : Alpine::PackageCache?
@bootstrapper : Bootstrap
@cmdd_provisioner : CMDDProvisioner

getter vm : QEMU::VM
getter interaction : QEMU::Interaction
getter run : Alpine::Run

def bootstrap : Bool
  @bootstrapper.call
end

def guest_provisioned? : Bool
  @bootstrapper.provisioned?
end

def guest_agent_ready? : Bool
  @bootstrapper.guest_agent_ready?
end

def install_cmdd : Nil
  raise "Guest bootstrap must complete before cmdd" unless guest_provisioned?
  @cmdd_provisioner.install
end

def run_cmdd(commands_file : String) : Nil
  @cmdd_provisioner.run(commands_file)
end

extend ISO
include Initialize
include Boot
include Terminate
