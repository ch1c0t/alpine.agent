# Ordered commands that must run through the login console before QEMU Guest Agent exists.
# After this plan completes, all remaining guest commands use the QGA API.
record Step,
  command : String,
  timeout : Time::Span,
  verify_shared_cache : Bool

def self.console_steps(cache_directory : String? = nil) : Array(Step)
  steps = [
    Step.new("setup-interfaces -ar", 120.seconds, false),
    Step.new("setup-apkrepos -1c", 120.seconds, false),
  ]

  if cache_directory
    steps << Step.new("modprobe 9pnet_virtio", 30.seconds, false)
    steps << Step.new("ls -d /sys/module/9pnet_virtio", 10.seconds, false)
    steps << Step.new("mkdir -p /mnt/shared", 30.seconds, false)
    steps << Step.new("mount -t 9p -o trans=virtio shared0 /mnt/shared", 30.seconds, true)
    steps << Step.new(Alpine::PackageCache.apk_add_command(cache_directory, ["qemu-guest-agent", "qemu-guest-agent-openrc"]), 180.seconds, false)
  else
    steps << Step.new("apk add qemu-guest-agent qemu-guest-agent-openrc", 180.seconds, false)
  end

  steps << Step.new("rc-update add qemu-guest-agent default", 30.seconds, false)
  steps << Step.new("rc-service qemu-guest-agent start", 30.seconds, false)
  steps
end
