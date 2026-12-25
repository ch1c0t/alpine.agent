require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "uses only the Agent-signed APK cache" do
    binary = Alpine::ISOProvisioner::BINARY
    builder = Alpine::BinaryBuilder.new(binary, nil, "agent-key-id")
    command = builder.command
    command.should contain("/apk-cache/agent/alpine-iso/")
    command.should contain("format: 3")
    command.should contain("definition: #{binary.fingerprint}")
    command.should contain("apk --keys-dir")
    command.should contain(" verify ")
    command.should contain("AGENT_APK_CACHE_HIT")
    command.should_not contain("/private/agent.rsa")
  end

  it "records the signing key and source in the cache manifest" do
    builder = Alpine::BinaryBuilder.new(
      Alpine::ISOProvisioner::BINARY, nil, "agent-key-id"
    )
    command = builder.sign_command
    command.should contain("key: agent-key-id")
    command.should contain("source: ")
    command.should contain("sha256sum")
    command.should contain("apk --sign-key")
    command.should contain("mkpkg")
    command.should contain("apk --keys-dir")
  end
end
