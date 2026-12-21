require "spec"
require "../../../src/alpine"

describe Alpine::Agent::Bootstrap::Plan do
  it "allows time for network, cache, and package operations" do
    cache = "/mnt/shared/alpine/apk-cache/v3.25/x86_64"
    timeouts = Alpine::Agent::Bootstrap::Plan.console_steps(cache).map(
      &.timeout
    )
    timeouts.should eq([
      120.seconds, 120.seconds, 30.seconds, 10.seconds, 30.seconds,
      30.seconds, 180.seconds, 30.seconds, 30.seconds,
    ])
  end
end
