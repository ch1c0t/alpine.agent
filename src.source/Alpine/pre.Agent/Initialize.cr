def initialize
  @run = Alpine::Run.new

  begin
    Logger.attach_file(@run.agent_log_path)
    iso_path = Alpine::Agent.iso_path
    disks = Dir.exists?("./disks") ? Dir.glob("./disks/*").select { |path| File.file?(path) && File.size(path) > 0 }.sort : [] of String

    if iso_path
      Log.info { "Booting Alpine ISO from #{iso_path}" }
    elsif disks.empty?
      raise "Alpine ISO not found at #{Alpine::Agent.default_iso_path}; no non-empty virtual disks found in ./disks. Set #{Alpine::Agent::ISO_ENV} to select another ISO."
    else
      Log.info { "Booting Alpine from disk #{disks.first}" }
    end
  rescue error
    @run.finish("failed", error.message)
    raise error
  end

  @run.set_boot_source(iso_path, iso_path ? [] of String : disks)
  vm, package_cache, interaction = initialize_guest_resources(iso_path)
  @vm = vm
  @package_cache = package_cache
  @interaction = interaction

  if cache = @package_cache
    Log.info { "Persistent Alpine APK cache: #{cache.host_directory}" }
  else
    Log.info { "Persistent Alpine APK cache is disabled for this boot source" }
  end

  guest_agent = Bootstrap::QMPGuestAgent.new(@vm, @interaction)
  console = Bootstrap::Console.new(@vm, @interaction, @run)
  console_setup = Bootstrap::ConsoleSetupRunner.new(console, @run, @package_cache)
  provisioner = Bootstrap::GuestProvisioner.new(guest_agent, @run, @package_cache)
  @bootstrapper = Bootstrap.new(@run, console_setup, guest_agent, provisioner)
  @terminated = false
end

private def initialize_guest_resources(iso_path : String?) : Tuple(QEMU::VM, Alpine::PackageCache?, QEMU::Interaction)
  vm = QEMU::VM.new(iso_path: iso_path, name: "Alpine")
  package_cache = if iso_path
    Alpine::PackageCache.for_iso(vm.shared_path, iso_path)
  else
    nil
  end
  interaction = QEMU::Interaction.new(vm)
  {vm, package_cache, interaction}
rescue error
  @run.finish("failed", error.message)
  raise error
end
