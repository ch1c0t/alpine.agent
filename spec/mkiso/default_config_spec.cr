require "spec"
require "../../src/alpine"

describe Alpine::MKISOConfig do
  it "defaults to the QEMU Guest Agent Virt configuration" do
    config = Alpine::MKISOConfig::DEFAULT_CONFIG
    config.should contain("qemu-guest-agent")
    config.should contain("qemu-guest-agent-openrc")
    config.should contain("font-terminus")
    config.should contain("kbd")
    config.should contain("consolefont")
    config.should contain("virtio_console")
    config.should contain("profile: virt")
    config.should contain("filename: alpine-virt-qga")
  end
end
