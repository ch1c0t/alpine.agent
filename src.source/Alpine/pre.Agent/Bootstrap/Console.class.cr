@vm : QEMU::VM
@interaction : QEMU::Interaction
@run : Alpine::Run

include PromptWait
include Execute
include Typing
include KeySender
include OCR

def initialize(
  @vm : QEMU::VM,
  @interaction : QEMU::Interaction,
  @run : Alpine::Run
)
end
