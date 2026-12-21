require "spec"
require "../../src/alpine"

describe Alpine::GuestConsole do
  it "recognizes guest setup and package failures" do
    errors = [
      "modprobe: module 9pnet_virtio not found in modules.dep",
      "mount: mounting shared0 on /mnt/shared failed: " +
        "No such file or directory",
      "ERROR: Unable to setup the cache: No such file or directory",
      "service qemu-guest-agent does not exist",
    ]
    errors.each do |output|
      Alpine::GuestConsole.command_error?(output).should be_true
    end
  end

  it "does not classify successful output or a root prompt as failure" do
    Alpine::GuestConsole.command_error?("localhost:~#").should be_false
    output = "Updating repository indexes... done."
    Alpine::GuestConsole.command_error?(output).should be_false
  end

  it "detects a missing host-created cache directory" do
    missing = "ls: /mnt/shared/alpine/apk-cache/v3.25/x86_64: "
    missing += "No such file or directory"
    Alpine::GuestConsole.command_error?(missing).should be_true
    visible = "drwxr-xr-x 2 root root 4096 /mnt/shared/alpine/apk-cache"
    Alpine::GuestConsole.command_error?(visible).should be_false
  end
end
