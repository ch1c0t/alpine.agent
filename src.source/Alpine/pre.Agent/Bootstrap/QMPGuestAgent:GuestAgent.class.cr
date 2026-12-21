@vm : QEMU::VM
@interaction : QEMU::Interaction

include Connection
include CommandExecution
include CopyFile

def initialize(@vm : QEMU::VM, @interaction : QEMU::Interaction)
end
