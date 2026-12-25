require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "builds and packages the Rust probe as a static executable" do
    binary = Alpine::RuntimeProbeInstaller::BINARY
    command = Alpine::BinaryBuilder.new(
      binary, nil, "agent-key-id"
    ).command
    binary.branch.should eq("main")
    command.should contain("apk add --no-cache")
    command.should contain("rustc --edition=2021 -C opt-level=1")
    command.should contain("target-feature=+crt-static")
    command.should contain("readelf -l")
    command.should contain("readelf -d")
    command.should contain("apk mkpkg")
    command.should contain("alpine-runtime-probe")
    command.should_not contain("apk --sign-key")
    command.should_not contain("/run/alpine-agent/private")
  end
end
