require "spec"
require "../../../src/alpine"

describe Alpine::Agent::Bootstrap::Plan do
  it "marks only the shared-cache mount for verification" do
    cache = "/mnt/shared/alpine/apk-cache/v3.25/x86_64"
    steps = Alpine::Agent::Bootstrap::Plan.console_steps(cache)
    commands = steps.select(&.verify_shared_cache).map(&.command)
    mount = "mount -t 9p -o trans=virtio shared0 /mnt/shared"
    commands.should eq([mount])
  end
end
