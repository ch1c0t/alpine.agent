@vm : QEMU::VM
@interaction : QEMU::Interaction

include Connection
include CommandExecution

def initialize(@vm : QEMU::VM, @interaction : QEMU::Interaction)
end
