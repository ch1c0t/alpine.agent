require "spec"
require "../../src/alpine"

describe Alpine::GuestConsole do
  it "extracts output after the latest echoed command" do
    transcript = "localhost:~# old-command\n-sh: old-command: not found\n"
    transcript += "localhost:~# ls -d /sys/module/9pnet_virtio\n"
    transcript += "/sys/module/9pnet_virtio\nlocalhost:~#"
    output = Alpine::GuestConsole.command_output(transcript)
    output.should eq("/sys/module/9pnet_virtio")
    Alpine::GuestConsole.command_error?(output).should be_false
  end

  it "preserves current errors and ignores earlier ones" do
    transcript = "localhost:~# old-command\n-sh: old-command: not found\n"
    transcript += "localhost:~# ls -d /sys/module/missing\n"
    transcript += "ls: /sys/module/missing: No such file or directory\n"
    transcript += "localhost:~#"
    output = Alpine::GuestConsole.command_output(transcript)
    Alpine::GuestConsole.command_error?(output).should be_true
  end
end
