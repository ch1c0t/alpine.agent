require "spec"
require "../../src/alpine"

describe Alpine::GuestConsole do
  it "does not treat the hostname in an echo as completion" do
    output = "localhost:~# ls -d /sys/module/9pnet_virtio"
    Alpine::GuestConsole.command_complete?(output).should be_false
  end

  it "recognizes a returned root prompt and cursor" do
    result = Alpine::GuestConsole.command_complete?("localhost :“# _")
    result.should be_true
  end

  it "waits for a prompt after command errors" do
    error = "modprobe: module 9pnet_virtio not found in modules.dep"
    Alpine::GuestConsole.command_complete?(error).should be_false
    transcript = "#{error}\nlocalhost:~#"
    Alpine::GuestConsole.command_complete?(transcript).should be_true
  end
end
