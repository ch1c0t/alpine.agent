require "spec"
require "../src/alpine"

describe Alpine::GuestConsole do
  describe ".font_path" do
    it "maps every supported height to its normal Terminus console font" do
      [12, 14, 16, 18, 20, 22, 24, 28, 32].each do |height|
        Alpine::GuestConsole.font_path(height).should eq("/usr/share/consolefonts/ter-1#{height}n.psf.gz")
      end
    end

    it "rejects unsupported heights" do
      [0, 13, 26, 40].each do |height|
        expect_raises(ArgumentError) do
          Alpine::GuestConsole.font_path(height)
        end
      end
    end
  end

  describe ".keycodes" do
    it "maps lowercase letters, digits, spaces, and hyphens to individual QEMU keys" do
      Alpine::GuestConsole.keycodes('a').should eq(["a"])
      Alpine::GuestConsole.keycodes('9').should eq(["9"])
      Alpine::GuestConsole.keycodes(' ').should eq(["spc"])
      Alpine::GuestConsole.keycodes('-').should eq(["minus"])
    end

    it "maps path punctuation and uses a simultaneous Shift+Minus chord for underscores" do
      Alpine::GuestConsole.keycodes('/').should eq(["slash"])
      Alpine::GuestConsole.keycodes('.').should eq(["dot"])
      Alpine::GuestConsole.keycodes('_').should eq(["shift", "minus"])
      Alpine::GuestConsole.keycodes('=').should eq(["equal"])
    end

    it "rejects characters without an explicit QEMU key mapping" do
      expect_raises(ArgumentError) do
        Alpine::GuestConsole.keycodes('$')
      end
    end

  end

  describe ".guest_console_input_timeout" do
    it "reserves typing time for every guest-console character" do
      command = "ls -ld /mnt/shared/alpine/apk-cache/v3.25/x86_64"
      Alpine::GuestConsole.input_timeout(command).should eq(command.size.seconds)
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
        Alpine::GuestConsole.command_error?(output).should be_true
      end
    end

    it "does not classify successful command output or a root prompt as failure" do
      Alpine::GuestConsole.command_error?("localhost:~#").should be_false
      Alpine::GuestConsole.command_error?("Updating repository indexes... done.").should be_false
    end

    it "recognizes when the host-created cache directory is not visible in the guest" do
      Alpine::GuestConsole.command_error?(
        "ls: /mnt/shared/alpine/apk-cache/v3.25/x86_64: No such file or directory"
      ).should be_true
      Alpine::GuestConsole.command_error?(
        "drwxr-xr-x 2 root root 4096 /mnt/shared/alpine/apk-cache/v3.25/x86_64"
      ).should be_false
    end
  end

  describe ".guest_console_command_complete?" do
    it "does not mistake the hostname in an echoed command for completion" do
      Alpine::GuestConsole.command_complete?(
        "localhost:~# ls -d /sys/module/9pnet_virtio"
      ).should be_false
    end

    it "recognizes a returned root prompt, including its cursor" do
      Alpine::GuestConsole.command_complete?(
        "localhost :“# _"
      ).should be_true
    end

    it "waits for the root prompt even when command output reports an error" do
      Alpine::GuestConsole.command_complete?(
        "modprobe: module 9pnet_virtio not found in modules.dep"
      ).should be_false
      Alpine::GuestConsole.command_complete?(
        "modprobe: module 9pnet_virtio not found in modules.dep\nlocalhost:~#"
      ).should be_true
    end
  end

  describe ".guest_console_command_output" do
    it "extracts only the output after the latest echoed command" do
      output = Alpine::GuestConsole.command_output(
        "localhost:~# old-command\n-sh: old-command: not found\n" +
        "localhost:~# ls -d /sys/module/9pnet_virtio\n" +
        "/sys/module/9pnet_virtio\nlocalhost:~#"
      )

      output.should eq("/sys/module/9pnet_virtio")
      Alpine::GuestConsole.command_error?(output).should be_false
    end

    it "keeps errors from the current command but ignores older errors" do
      output = Alpine::GuestConsole.command_output(
        "localhost:~# old-command\n-sh: old-command: not found\n" +
        "localhost:~# ls -d /sys/module/missing\n" +
        "ls: /sys/module/missing: No such file or directory\nlocalhost:~#"
      )

      Alpine::GuestConsole.command_error?(output).should be_true
    end
  end

  describe ".guest_console_prompt?" do
    it "recognizes the normal root prompt" do
      Alpine::GuestConsole.prompt?("setup complete\nlocalhost:~#").should be_true
    end

    it "recognizes the prompt from the captured Alpine console transcript" do
      Alpine::GuestConsole.prompt?("udhcpc: lease of 10.0.2.15 obtained\nlocalhost :“# _").should be_true
    end

    it "recognizes a prompt when the cursor is reported on a separate line" do
      Alpine::GuestConsole.prompt?("localhost :“#\n_").should be_true
    end

    it "does not confuse the prompt in an echoed command with command completion" do
      Alpine::GuestConsole.prompt?("localhost:~# setup-interfaces -ar").should be_false
    end

    it "does not treat an arbitrary hash as a root prompt" do
      Alpine::GuestConsole.prompt?("Starting service...\n#").should be_false
    end
  end
end
