def append_shared_mount(steps, verify_cache : Bool) : Nil
  steps << Step.new("modprobe 9pnet_virtio", 30.seconds, false)
  steps << Step.new("ls -d /sys/module/9pnet_virtio", 10.seconds, false)
  steps << Step.new("mkdir -p /mnt/shared", 30.seconds, false)
  mount = "mount -t 9p -o trans=virtio shared0 /mnt/shared"
  steps << Step.new(mount, 30.seconds, verify_cache)
end
