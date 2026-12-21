require "spec"
require "../../src/alpine"

describe Alpine::GuestConsole do
  it "reserves typing time for each guest-console character" do
    command = "ls -ld /mnt/shared/alpine/apk-cache/v3.25/x86_64"
    Alpine::GuestConsole.input_timeout(command).should eq(
      command.size.seconds
    )
  end
end
