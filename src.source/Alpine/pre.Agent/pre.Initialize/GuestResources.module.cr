private def initialize_guest_resources(
  iso_path : String?
) : Tuple(QEMU::VM, Alpine::PackageCache?, QEMU::Interaction)
  vm = QEMU::VM.new(iso_path: iso_path, name: "Alpine")
  cache = if iso_path
    Alpine::PackageCache.for_iso(vm.shared_path, iso_path)
  end
  interaction = QEMU::Interaction.new(vm)
  {vm, cache, interaction}
rescue error
  @run.finish("failed", error.message)
  raise error
end
