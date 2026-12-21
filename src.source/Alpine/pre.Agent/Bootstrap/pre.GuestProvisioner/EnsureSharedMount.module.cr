def ensure_shared_mount : Nil
  mount_command = [
    "modprobe 9pnet_virtio",
    "mkdir -p /mnt/shared",
    "if ! grep -q ' /mnt/shared ' /proc/mounts; then " +
      "mount -t 9p -o trans=virtio shared0 /mnt/shared; fi",
  ].join(" && ")
  @run.bootstrap_step("ensure shared 9p mount") do
    @guest_agent.execute(mount_command)
  end
end
