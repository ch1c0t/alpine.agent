require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "builds the pinned generated alpine.iso source without Ruby" do
    binary = Alpine::ISOProvisioner::BINARY
    command = Alpine::BinaryBuilder.new(binary, nil).command

    binary.revision.should eq(
      "c259c9d36d2ec4c84c8d9002d0bf3e07c122e65b"
    )
    command.should contain("git -C \"$work\" fetch --depth 1")
    command.should contain("crystal build 'src/bin/alpine.iso.cr'")
    command.should contain("--release --static --no-debug")
    command.should contain("pcre2-static")
    command.should contain("yaml-static")
    command.should contain("readelf -l")
    command.should contain("readelf -d")
    command.should contain("linkage: static")
    command.should_not contain("shards install")
    command.should_not contain("ruby")
    command.should_not contain("bundle")
  end
end
