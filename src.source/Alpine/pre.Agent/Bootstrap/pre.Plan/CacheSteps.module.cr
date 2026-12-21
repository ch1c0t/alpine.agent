def append_cache_steps(steps, directory : String?) : Nil
  return append_default_packages(steps) unless directory
  steps << Step.new("modprobe 9pnet_virtio", 30.seconds, false)
  steps << Step.new("ls -d /sys/module/9pnet_virtio", 10.seconds, false)
  steps << Step.new("mkdir -p /mnt/shared", 30.seconds, false)
  mount = "mount -t 9p -o trans=virtio shared0 /mnt/shared"
  steps << Step.new(mount, 30.seconds, true)
  command = Alpine::PackageCache.apk_add_command(
    directory, ["qemu-guest-agent", "qemu-guest-agent-openrc"]
  )
  steps << Step.new(command, 180.seconds, false)
end

private def append_default_packages(steps) : Nil
  command = "apk add qemu-guest-agent qemu-guest-agent-openrc"
  steps << Step.new(command, 180.seconds, false)
end
