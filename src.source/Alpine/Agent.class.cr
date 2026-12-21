ISO_ENV = "ALPINE_AGENT_ISO"
DEFAULT_ISO_FILENAME = "alpine-virt-3.25.1-x86_64.iso"

@vm : QEMU::VM
@interaction : QEMU::Interaction
@package_cache : Alpine::PackageCache?
@bootstrapper : Bootstrap

getter vm : QEMU::VM
getter interaction : QEMU::Interaction
getter run : Alpine::Run

extend ISO
include Initialize
include Boot
include Terminate
