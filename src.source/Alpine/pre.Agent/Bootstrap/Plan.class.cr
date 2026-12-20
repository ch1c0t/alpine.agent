# Ordered commands that must run through the login console before QEMU Guest Agent exists.
# After this plan completes, all remaining guest commands use the QGA API.
alias Step = NamedTuple(command: String, timeout: Time::Span, verify_shared_cache: Bool)

def self.console_steps(cache_directory : String? = nil) : Array(Step)
  steps = [
    {command: "setup-interfaces -ar", timeout: 120.seconds, verify_shared_cache: false},
    {command: "setup-apkrepos -1c", timeout: 120.seconds, verify_shared_cache: false},
  ] of Step

  if cache_directory
    steps << {command: "modprobe 9pnet_virtio", timeout: 30.seconds, verify_shared_cache: false}
    steps << {command: "ls -d /sys/module/9pnet_virtio", timeout: 10.seconds, verify_shared_cache: false}
    steps << {command: "mkdir -p /mnt/shared", timeout: 30.seconds, verify_shared_cache: false}
    steps << {command: "mount -t 9p -o trans=virtio shared0 /mnt/shared", timeout: 30.seconds, verify_shared_cache: true}
    steps << {command: Alpine::PackageCache.apk_add_command(cache_directory, ["qemu-guest-agent", "qemu-guest-agent-openrc"]), timeout: 180.seconds, verify_shared_cache: false}
  else
    steps << {command: "apk add qemu-guest-agent qemu-guest-agent-openrc", timeout: 180.seconds, verify_shared_cache: false}
  end

  steps << {command: "rc-update add qemu-guest-agent default", timeout: 30.seconds, verify_shared_cache: false}
  steps << {command: "rc-service qemu-guest-agent start", timeout: 30.seconds, verify_shared_cache: false}
  steps
end
