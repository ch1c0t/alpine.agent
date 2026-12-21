def copy_file(source_path : String, guest_path : String) : Int64
  QEMU::GuestAgent.new(@vm.guest_agent_path).copy_file(
    source_path, guest_path
  )
end
