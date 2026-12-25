require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "builds and signs alpine.iso from the main branch" do
    binary = Alpine::ISOProvisioner::BINARY
    builder = Alpine::BinaryBuilder.new(binary, nil, "agent-key-id")
    command = builder.command
    binary.branch.should eq("main")
    binary.package_name.should eq("alpine-iso")
    command.should contain("git init")
    command.should contain("fetch --depth 1")
    command.should contain("crystal build 'src/bin/alpine.iso.cr'")
    command.should contain("--release --static")
    command.should contain("readelf -l")
    command.should contain("readelf -d")
    command.should contain("agent-build")
    command.should_not contain("apk --sign-key")
    builder.sign_command.should contain("apk --sign-key")
  end
end
