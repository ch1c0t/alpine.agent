require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "installs using Alpine and Agent public keys" do
    builder = Alpine::BinaryBuilder.new(
      Alpine::ISOProvisioner::BINARY, nil, "agent-key-id"
    )
    command = builder.command
    command.should contain("--no-network")
    command.should contain("--force-non-repository")
    command.should contain("cp -a /etc/apk/keys/. ")
    command.should contain(
      "install -m 644 '/run/alpine-agent/keyring/agent.rsa.pub'"
    )
    command.should contain(
      "--keys-dir '/run/alpine-agent/install-keyring' add"
    )
    command.should_not contain(
      "--keys-dir '/run/alpine-agent/keyring' add"
    )
    command.should contain(
      "apk --keys-dir '/run/alpine-agent/keyring' verify"
    )
    command.should_not contain("install -m 755")
  end
end
