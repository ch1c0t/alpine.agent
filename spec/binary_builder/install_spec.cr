require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "installs the cached executable atomically" do
    command = Alpine::BinaryBuilder.new(
      Alpine::ISOProvisioner::BINARY, nil
    ).command

    command.should contain("/mnt/shared/alpine/bin/alpine.iso/")
    command.should contain("install -m 755 \"$cache\"")
    command.should contain("mv -f \"$temporary\"")
    command.should contain("/usr/local/bin/alpine.iso")
  end
end
