require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "installs only through APK with the Agent keyring" do
    builder = Alpine::BinaryBuilder.new(
      Alpine::ISOProvisioner::BINARY, nil, "agent-key-id"
    )
    command = builder.command
    command.should contain("apk --keys-dir")
    command.should contain("add --no-network")
    command.should contain("alpine-iso")
    command.should_not contain("install -m 755")
    builder.sign_command.should contain("verify")
  end
end
