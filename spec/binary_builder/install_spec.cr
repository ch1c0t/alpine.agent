require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "installs only through the Agent-only APK keyring" do
    builder = Alpine::BinaryBuilder.new(
      Alpine::ISOProvisioner::BINARY, nil, "agent-key-id"
    )
    command = builder.command
    command.should contain("--no-network")
    command.should contain("--force-non-repository")
    command.should contain("--keys-dir")
    command.should contain("add \"$package\"")
    command.should_not contain("install -m 755")
    builder.sign_command.should contain("verify")
  end
end
