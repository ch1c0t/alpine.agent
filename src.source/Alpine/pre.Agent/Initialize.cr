include BootSource
include GuestResources
include CacheLogging
include Provisioners

def initialize
  @run = Alpine::Run.new
  begin
    Logger.attach_file(@run.agent_log_path)
    iso_path, disks = resolve_boot_source
    @run.set_boot_source(iso_path, disks)
  rescue error
    @run.finish("failed", error.message)
    raise error
  end

  vm, cache, interaction = initialize_guest_resources(iso_path)
  @vm = vm
  @package_cache = cache
  @interaction = interaction
  log_package_cache
  @bootstrapper = Bootstrap.new(
    @vm, @interaction, @run, @package_cache
  )
  guest_agent = Bootstrap::QMPGuestAgent.new(@vm, @interaction)
  @cmdd_provisioner, @iso_provisioner,
    @binary_updater, @runtime_probe_installer =
      build_provisioners(guest_agent)
  @iso_build_mutex = Mutex.new; @terminated = false
end
