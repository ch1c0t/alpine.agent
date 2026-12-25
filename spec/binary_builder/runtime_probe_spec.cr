require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "builds the Rust probe as a static musl executable" do
    binary = Alpine::RuntimeProbeInstaller::BINARY
    command = Alpine::BinaryBuilder.new(binary, nil).command
    binary.branch.should eq("main")
    command.should contain("apk add --no-cache binutils git rust")
    command.should contain("rustc --edition=2021 -C opt-level=1")
    command.should contain("target-feature=+crt-static")
    command.should contain("RUSTC_VERSION")
    command.should contain("readelf -l")
    command.should contain("readelf -d")
    command.should_not contain("crystal build")
  end
end
