require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "checks signed metadata for source and build fingerprints" do
    binary = Alpine::ISOProvisioner::BINARY
    builder = Alpine::BinaryBuilder.new(
      binary, nil, "agent-key-id"
    )
    command = builder.command
    command.should contain("/apk-cache/agent/alpine-iso/")
    command.should contain("apk adbdump --format json")
    command.should contain(binary.package_name)
    command.should contain("verify")
    command.should contain(binary.revision)
    command.should contain(binary.fingerprint)
    command.should contain("AGENT_APK_CACHE_HIT")
    command.should_not contain("/private/agent.rsa")
  end

  it "records key and source in the signed APK manifest" do
    builder = Alpine::BinaryBuilder.new(
      Alpine::ISOProvisioner::BINARY, nil, "agent-key-id"
    )
    command = builder.sign_command
    command.should contain("key: agent-key-id")
    command.should contain("source: ")
    command.should contain("sha256sum")
    command.should contain("apk --sign-key")
    command.should contain("mkpkg")
    command.should contain("verify")
  end
end
