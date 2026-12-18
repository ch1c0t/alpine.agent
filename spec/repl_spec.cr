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

  describe ".guest_agent_bootstrap_steps" do
    it "configures networking, mirrors, the agent package, and the service in order" do
      commands = Alpine::REPL.guest_agent_bootstrap_steps.map { |step| step[0] }
      commands.should eq([
        "setup-interfaces -ar",
        "setup-apkrepos -1c",
        "apk add qemu-guest-agent qemu-guest-agent-openrc",
        "rc-update add qemu-guest-agent default",
        "rc-service qemu-guest-agent start",
      ])
    end

    it "uses only lowercase letters, digits, spaces, and hyphens for simulated console input" do
      Alpine::REPL.guest_agent_bootstrap_steps.each do |command, _timeout|
        command.matches?(/\A[a-z0-9 -]+\z/).should be_true
      end
    end

    it "allows enough time for network setup and package installation" do
      timeouts = Alpine::REPL.guest_agent_bootstrap_steps.map { |step| step[1] }
      timeouts.should eq([120.seconds, 120.seconds, 180.seconds, 30.seconds, 30.seconds])
    end
  end

  describe ".guest_console_prompt?" do
    it "recognizes a root prompt at the end of the latest console output" do
      Alpine::REPL.guest_console_prompt?("setup complete\nlocalhost:~#").should be_true
    end

    it "does not confuse the prompt in an echoed command with command completion" do
      Alpine::REPL.guest_console_prompt?("localhost:~# apk add qemu-guest-agent").should be_false
    end

    it "tolerates whitespace inserted by OCR" do
      Alpine::REPL.guest_console_prompt?("localhost : ~ #").should be_true
    end
  end
end
