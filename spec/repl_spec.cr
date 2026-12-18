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
    it "configures networking, mounts the shared cache, installs the agent, and starts its service in order" do
      commands = Alpine::REPL.guest_agent_bootstrap_steps("/mnt/shared/alpine/apk-cache/v3.25/x86_64").map { |step| step[0] }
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
      commands = Alpine::REPL.guest_agent_bootstrap_steps.map { |step| step[0] }
      commands.should eq([
        "setup-interfaces -ar",
        "setup-apkrepos -1c",
        "apk add qemu-guest-agent qemu-guest-agent-openrc",
        "rc-update add qemu-guest-agent default",
        "rc-service qemu-guest-agent start",
      ])
    end

    it "uses only supported punctuation and shell-safe characters for simulated console input" do
      Alpine::REPL.guest_agent_bootstrap_steps("/mnt/shared/alpine/apk-cache/v3.25/x86_64").each do |command, _timeout|
        command.matches?(/\A[a-z0-9_\/.= -]+\z/).should be_true
      end
    end

    it "allows enough time for network setup, cache mounting, and package installation" do
      timeouts = Alpine::REPL.guest_agent_bootstrap_steps("/mnt/shared/alpine/apk-cache/v3.25/x86_64").map { |step| step[1] }
      timeouts.should eq([120.seconds, 120.seconds, 30.seconds, 10.seconds, 30.seconds, 30.seconds, 180.seconds, 30.seconds, 30.seconds])
    end
  end

  describe ".console_keycodes" do
    it "maps lowercase letters, digits, spaces, and hyphens to individual QEMU keys" do
      Alpine::REPL.console_keycodes('a').should eq(["a"])
      Alpine::REPL.console_keycodes('9').should eq(["9"])
      Alpine::REPL.console_keycodes(' ').should eq(["spc"])
      Alpine::REPL.console_keycodes('-').should eq(["minus"])
    end

    it "maps path punctuation and uses a simultaneous Shift+Minus chord for underscores" do
      Alpine::REPL.console_keycodes('/').should eq(["slash"])
      Alpine::REPL.console_keycodes('.').should eq(["dot"])
      Alpine::REPL.console_keycodes('_').should eq(["shift", "minus"])
      Alpine::REPL.console_keycodes('=').should eq(["equal"])
    end

    it "rejects characters without an explicit QEMU key mapping" do
      expect_raises(ArgumentError) do
        Alpine::REPL.console_keycodes(' do
    it "recognizes module, mount, and APK failures from the guest console" do
      [
        "modprobe: module 9pnet_virtio not found in modules.dep",
        "mount: mounting shared0 on /mnt/shared failed: No such file or directory",
        "ERROR: Unable to setup the cache: No such file or directory",
        "service qemu-guest-agent does not exist",
      ].each do |output|
        Alpine::REPL.guest_console_command_error?(output).should be_true
      end
    end

    it "does not classify successful command output or a root prompt as failure" do
      Alpine::REPL.guest_console_command_error?("localhost:~#").should be_false
      Alpine::REPL.guest_console_command_error?("Updating repository indexes... done.").should be_false
    end

    it "recognizes when the host-created cache directory is not visible in the guest" do
      Alpine::REPL.guest_console_command_error?(
        "ls: /mnt/shared/alpine/apk-cache/v3.25/x86_64: No such file or directory"
      ).should be_true
      Alpine::REPL.guest_console_command_error?(
        "drwxr-xr-x 2 root root 4096 /mnt/shared/alpine/apk-cache/v3.25/x86_64"
      ).should be_false
    end
  end

  describe ".guest_console_prompt?" do
    it "recognizes the normal root prompt" do
      Alpine::REPL.guest_console_prompt?("setup complete\nlocalhost:~#").should be_true
    end

    it "recognizes the prompt from the captured Alpine console transcript" do
      Alpine::REPL.guest_console_prompt?("udhcpc: lease of 10.0.2.15 obtained\nlocalhost :“# _").should be_true
    end

    it "recognizes a prompt when the cursor is reported on a separate line" do
      Alpine::REPL.guest_console_prompt?("localhost :“#\n_").should be_true
    end

    it "does not confuse the prompt in an echoed command with command completion" do
      Alpine::REPL.guest_console_prompt?("localhost:~# setup-interfaces -ar").should be_false
    end

    it "does not treat an arbitrary hash as a root prompt" do
      Alpine::REPL.guest_console_prompt?("Starting service...\n#").should be_false
    end
  end
end
)
      end
    end

    it "can map every character in the cache-enabled bootstrap commands" do
      Alpine::REPL.guest_agent_bootstrap_steps("/mnt/shared/alpine/apk-cache/v3.25/x86_64").each do |command, _timeout|
        command.each_char do |character|
          Alpine::REPL.console_keycodes(character).should_not be_empty
        end
      end
    end
  end

  describe ".guest_console_command_error?" do
    it "recognizes module, mount, and APK failures from the guest console" do
      [
        "modprobe: module 9pnet_virtio not found in modules.dep",
        "mount: mounting shared0 on /mnt/shared failed: No such file or directory",
        "ERROR: Unable to setup the cache: No such file or directory",
        "service qemu-guest-agent does not exist",
      ].each do |output|
        Alpine::REPL.guest_console_command_error?(output).should be_true
      end
    end

    it "does not classify successful command output or a root prompt as failure" do
      Alpine::REPL.guest_console_command_error?("localhost:~#").should be_false
      Alpine::REPL.guest_console_command_error?("Updating repository indexes... done.").should be_false
    end

    it "recognizes when the host-created cache directory is not visible in the guest" do
      Alpine::REPL.guest_console_command_error?(
        "ls: /mnt/shared/alpine/apk-cache/v3.25/x86_64: No such file or directory"
      ).should be_true
      Alpine::REPL.guest_console_command_error?(
        "drwxr-xr-x 2 root root 4096 /mnt/shared/alpine/apk-cache/v3.25/x86_64"
      ).should be_false
    end
  end

  describe ".guest_console_prompt?" do
    it "recognizes the normal root prompt" do
      Alpine::REPL.guest_console_prompt?("setup complete\nlocalhost:~#").should be_true
    end

    it "recognizes the prompt from the captured Alpine console transcript" do
      Alpine::REPL.guest_console_prompt?("udhcpc: lease of 10.0.2.15 obtained\nlocalhost :“# _").should be_true
    end

    it "recognizes a prompt when the cursor is reported on a separate line" do
      Alpine::REPL.guest_console_prompt?("localhost :“#\n_").should be_true
    end

    it "does not confuse the prompt in an echoed command with command completion" do
      Alpine::REPL.guest_console_prompt?("localhost:~# setup-interfaces -ar").should be_false
    end

    it "does not treat an arbitrary hash as a root prompt" do
      Alpine::REPL.guest_console_prompt?("Starting service...\n#").should be_false
    end
  end
end
