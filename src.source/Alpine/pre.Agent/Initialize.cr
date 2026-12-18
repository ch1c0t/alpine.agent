def initialize
  iso = File.expand_path(File.join(ENV.fetch("HOME"), "Downloads", "ISOs", "alpine-virt-3.25.1-x86_64.iso"))
  iso_path = File.file?(iso) && File.size(iso) > 0 ? iso : nil
  disks = Dir.exists?("./disks") ? Dir.glob("./disks/*").select { |path| File.file?(path) && File.size(path) > 0 }.sort : [] of String

  if iso_path
    Log.info { "Booting Alpine ISO from #{iso_path}" }
  elsif disks.empty?
    raise "Alpine ISO not found at #{iso}; no non-empty virtual disks found in ./disks"
  else
    Log.info { "Booting Alpine from disk #{disks.first}" }
  end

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
end
