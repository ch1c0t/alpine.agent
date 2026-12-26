require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "builds and packages the Rust probe as a static executable" do
    binary = Alpine::RuntimeProbeInstaller::BINARY
    builder = Alpine::BinaryBuilder.new(
      binary, nil, "agent-key-id"
    )
    command = builder.command
    binary.branch.should eq("main")
    command.should contain(
      "apk $apk_repositories --no-network --cache-dir"
    )
    command.should contain("/mnt/shared/alpine/apk-cache/v")
    command.should contain(
      "apk $apk_repositories --cache-dir \"$apk_cache\" update"
    )
    command.should contain("rustc --edition=2021 -C opt-level=1")
    command.should contain("target-feature=+crt-static")
    command.should contain("readelf -l")
    command.should contain("readelf -d")
    command.should contain("su -s /bin/sh")
    command.should contain("agent-build")
    command.should_not contain("apk --sign-key")
    builder.sign_command.should contain("apk --sign-key")
    builder.sign_command.should contain("mkpkg")
  end
end
