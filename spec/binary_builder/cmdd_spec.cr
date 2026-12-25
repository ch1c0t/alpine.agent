require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "installs Shards and compiles cmdd as an unprivileged user" do
    binary = Alpine::CMDD::BINARY
    builder = Alpine::BinaryBuilder.new(binary, nil, "agent-key-id")
    command = builder.command
    command.should contain("apk add --no-cache")
    command.should contain("shards")
    command.should contain("shards install")
    command.should contain("crystal build 'src/bin/cmdd.cr'")
    command.should contain("--release --static")
    command.should contain("pcre2-static")
    command.should contain("yaml-static")
    command.should contain("readelf -l")
    command.should contain("readelf -d")
    command.should contain("agent-build")
    command.should_not contain("apk --sign-key")
    builder.sign_command.should contain("apk --sign-key")
  end
end
