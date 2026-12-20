require "spec"
require "../src/alpine"

describe Alpine::GuestAgentBootstrapPlan do
  describe ".console_steps" do
    it "configures networking, mounts the shared cache, installs the agent, and starts its service in order" do
      commands = Alpine::GuestAgentBootstrapPlan.console_steps("/mnt/shared/alpine/apk-cache/v3.25/x86_64").map { |step| step[:command] }
      commands.should eq([
        "setup-interfaces -ar",
        "setup-apkrepos -1c",
        "modprobe 9pnet_virtio",
        "ls -d /sys/module/9pnet_virtio",
        "mkdir -p /mnt/shared",
        "mount -t 9p -o trans=virtio shared0 /mnt/shared",
        "apk --cache-dir /mnt/shared/alpine/apk-cache/v3.25/x86_64 --cache-predownload add qemu-guest-agent qemu-guest-agent-openrc",
        "rc-update add qemu-guest-agent default",
        "rc-service qemu-guest-agent start",
      ])
    end

    it "keeps the no-cache fallback available for unrecognized boot images" do
      commands = Alpine::GuestAgentBootstrapPlan.console_steps.map { |step| step[:command] }
      commands.should eq([
        "setup-interfaces -ar",
        "setup-apkrepos -1c",
        "apk add qemu-guest-agent qemu-guest-agent-openrc",
        "rc-update add qemu-guest-agent default",
        "rc-service qemu-guest-agent start",
      ])
    end

    it "marks only the mount step for shared-cache verification" do
      verification_steps = Alpine::GuestAgentBootstrapPlan.console_steps("/mnt/shared/alpine/apk-cache/v3.25/x86_64")
        .select { |step| step[:verify_shared_cache] }
        .map { |step| step[:command] }
      verification_steps.should eq(["mount -t 9p -o trans=virtio shared0 /mnt/shared"])
    end

    it "uses only characters supported by the simulated guest-console keyboard" do
      Alpine::GuestAgentBootstrapPlan.console_steps("/mnt/shared/alpine/apk-cache/v3.25/x86_64").each do |step|
        step[:command].each_char do |character|
          Alpine::GuestConsole.keycodes(character).should_not be_empty
        end
      end
    end

    it "allows enough time for network setup, cache mounting, and package installation" do
      timeouts = Alpine::GuestAgentBootstrapPlan.console_steps("/mnt/shared/alpine/apk-cache/v3.25/x86_64").map { |step| step[:timeout] }
      timeouts.should eq([120.seconds, 120.seconds, 30.seconds, 10.seconds, 30.seconds, 30.seconds, 180.seconds, 30.seconds, 30.seconds])
    end
  end
end
