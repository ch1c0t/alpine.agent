require "spec"
require "../../../src/alpine"

describe Alpine::Agent::Bootstrap::Plan do
  it "configures network, cache, agent packages, and service" do
    cache = "/mnt/shared/alpine/apk-cache/v3.25/x86_64"
    commands = Alpine::Agent::Bootstrap::Plan.console_steps(cache).map(
      &.command
    )
    commands.should eq([
      "setup-interfaces -ar",
      "setup-apkrepos -1c",
      "modprobe 9pnet_virtio",
      "ls -d /sys/module/9pnet_virtio",
      "mkdir -p /mnt/shared",
      "mount -t 9p -o trans=virtio shared0 /mnt/shared",
      "apk --cache-dir #{cache} --cache-predownload add " +
        "qemu-guest-agent qemu-guest-agent-openrc",
      "rc-update add qemu-guest-agent default",
      "rc-service qemu-guest-agent start",
    ])
  end

  it "mounts the shared directory without a package cache" do
    commands = Alpine::Agent::Bootstrap::Plan.console_steps.map(&.command)
    mount = "mount -t 9p -o trans=virtio shared0 /mnt/shared"
    commands.should contain(mount)
    agent = "apk add qemu-guest-agent qemu-guest-agent-openrc"
    commands.should contain(agent)
  end
end
