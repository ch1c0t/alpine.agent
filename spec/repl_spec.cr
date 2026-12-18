require "spec"
require "../src/alpine"

describe Alpine::REPL do
  describe ".font_path" do
    it "maps every supported height to its normal Terminus console font" do
      [12, 14, 16, 18, 20, 22, 24, 28, 32].each do |height|
        Alpine::REPL.font_path(height).should eq("/usr/share/consolefonts/ter-1#{height}n.psf.gz")
      end
    end

    it "rejects unsupported heights" do
      [0, 13, 26, 40].each do |height|
        expect_raises(ArgumentError) do
          Alpine::REPL.font_path(height)
        end
      end
    end
  end

  describe ".guest_agent_bootstrap_command" do
    it "configures DHCP before trying to discover Alpine mirrors" do
      command = Alpine::REPL.guest_agent_bootstrap_command
      interface_setup = command.index("setup-interfaces -ar").not_nil!
      mirror_setup = command.index("setup-apkrepos -1c").not_nil!
      (interface_setup < mirror_setup).should be_true
    end

    it "installs and enables the QEMU Guest Agent" do
      command = Alpine::REPL.guest_agent_bootstrap_command
      command.should contain("apk add qemu-guest-agent qemu-guest-agent-openrc")
      command.should contain("rc-update add qemu-guest-agent default")
      command.should contain("rc-service qemu-guest-agent start")
    end

    it "always emits a completion marker so bootstrap errors do not wait forever" do
      command = Alpine::REPL.guest_agent_bootstrap_command
      command.ends_with?("; echo QEMU_BOOTSTRAP_COMMAND_FINISHED").should be_true
      command.includes?("/").should be_false
      command.includes?("|").should be_false
    end
  end
end
