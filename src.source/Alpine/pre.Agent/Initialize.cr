def initialize
  @run = Alpine::Run.new

  begin
    iso_path = Alpine::Agent.iso_path
    disks = Dir.exists?("./disks") ? Dir.glob("./disks/*").select { |path| File.file?(path) && File.size(path) > 0 }.sort : [] of String

    if iso_path
      Log.info { "Booting Alpine ISO from #{iso_path}" }
    elsif disks.empty?
      raise "Alpine ISO not found at #{Alpine::Agent.default_iso_path}; no non-empty virtual disks found in ./disks. Set #{Alpine::Agent::ISO_ENV} to select another ISO."
    else
      Log.info { "Booting Alpine from disk #{disks.first}" }
    end

    @run.set_boot_source(iso_path, iso_path ? [] of String : disks)
    @vm = QEMU::VM.new(iso_path: iso_path, name: "Alpine")
    @package_cache = if iso_path
      Alpine::PackageCache.for_iso(@vm.shared_path, iso_path)
    else
      nil
    end

    if cache = @package_cache
      Log.info { "Persistent Alpine APK cache: #{cache.host_directory}" }
    else
      Log.info { "Persistent Alpine APK cache is disabled for this boot source" }
    end

    @interaction = QEMU::Interaction.new(@vm)
    @bootstrap_mutex = Mutex.new
    @bootstrap_running = false
    @guest_provisioned = false
    @terminated = false
  rescue error
    @run.finish("failed", error.message)
    raise
  end
end
