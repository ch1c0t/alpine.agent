require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "installs Shards dependencies before compiling cmdd" do
    binary = Alpine::CMDD::BINARY
    command = Alpine::BinaryBuilder.new(binary, nil).command

    command.should contain("apk add --no-cache")
    command.should contain("shards")
    command.should contain("shards install")
    command.should contain("Resolving Shards dependencies")
    command.should contain("Shards dependencies installed")
    command.should contain("Compiling static cmdd")
    command.should contain("Compilation completed")
    command.should contain("Verifying static linkage")
    command.should contain("Static linkage verified")
    command.should contain("Storing cached binary")
    command.should contain("crystal build 'src/bin/cmdd.cr'")
    command.should contain("--release --static --no-debug")
    command.should contain("pcre2-static")
    command.should contain("yaml-static")
    command.should_not contain("ruby")
    command.should_not contain("bundle")
  end
end
