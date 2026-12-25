@vm : QEMU::VM
@interaction : QEMU::Interaction

include Connection
include CommandExecution

def initialize(@vm : QEMU::VM, @interaction : QEMU::Interaction)
end

def write_file(path : String, content : String) : Nil
  GuestFileWriter.new(@vm.guest_agent_path).write(path, content)
end
