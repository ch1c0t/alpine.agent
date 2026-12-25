require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "does not expose the signing key during source compilation" do
    builder = Alpine::BinaryBuilder.new(
      Alpine::CMDD::BINARY, nil, "agent-key-id"
    )
    command = builder.command
    command.should contain("agent-build")
    command.should contain("readelf -d")
    command.should contain("/run/alpine-agent/package-root")
    command.should_not contain("/private/agent.rsa")
    command.should_not contain("apk --sign-key")
    signing = builder.sign_command
    signing.should contain("apk --sign-key")
    signing.should contain("verify")
  end
end
