ISO_ENV = "ALPINE_AGENT_ISO"
DEFAULT_ISO_FILENAME = "alpine-virt-3.25.1-x86_64.iso"
@vm : QEMU::VM
@interaction : QEMU::Interaction
@package_cache : Alpine::PackageCache?
@bootstrapper : Bootstrap
@cmdd_provisioner : CMDDProvisioner
@iso_provisioner : ISOProvisioner
@binary_updater : BinaryUpdater
@apk_installer : APKInstaller
@runtime_probe_installer : RuntimeProbeInstaller
@iso_build_mutex : Mutex
@iso_build_running = false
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
extend ISO
include Initialize
include Boot
include CMDDIntegration
include BinaryUpdate
include RuntimeProbe
include ISOBuildExecution
include ISOBuild
include MKISO
include ISOValidation
include ISOUpdate
include Terminate
