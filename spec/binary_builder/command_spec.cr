require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  describe "alpine.iso" do
    it "builds the committed source tree without Ruby, Bundler, or Shards" do
      builder = Alpine::BinaryBuilder.new(
        Alpine::ISOProvisioner::BINARY, nil
      )
      command = builder.command

      command.should contain("crystal build 'src/bin/alpine.iso.cr'")
      command.should contain("--release --static --no-debug")
      command.should contain("apk add --no-cache")
      command.should contain("pcre2-static")
      command.should contain("yaml-static")
      command.should contain("git fetch --depth 1")
      command.should contain("readelf -l")
      command.should contain("readelf -d")
      command.should contain("linkage: static")
      command.should_not contain("shards install")
      command.should_not contain("ruby")
      command.should_not contain("bundle")
    end
  end

  describe "cmdd" do
    it "installs Shards dependencies before compiling its committed source" do
      builder = Alpine::BinaryBuilder.new(Alpine::CMDD::BINARY, nil)
      command = builder.command

      command.should contain("apk add --no-cache")
      command.should contain(" shards ")
      command.should contain("shards install")
      command.should contain("crystal build 'src/bin/cmdd.cr'")
      command.should contain("--release --static --no-debug")
      command.should contain("pcre2-static")
      command.should contain("yaml-static")
      command.should_not contain("ruby")
      command.should_not contain("bundle")
    end
  end

  it "validates source, architecture, definition, compiler, and checksum" do
    command = Alpine::BinaryBuilder.new(
      Alpine::ISOProvisioner::BINARY, nil
    ).command

    command.should contain("format: 1")
    command.should contain("source: #{Alpine::ISOProvisioner::SOURCE_REVISION}")
    command.should contain("architecture: $(uname -m)")
    command.should contain("definition: #{Alpine::ISOProvisioner::BINARY.fingerprint}")
    command.should contain("compiler: $compiler_version")
    command.should contain("sha256sum -c")
  end

  it "installs the verified cached executable atomically" do
    command = Alpine::BinaryBuilder.new(
      Alpine::ISOProvisioner::BINARY, nil
    ).command

    command.should contain("/mnt/shared/alpine/bin/alpine.iso/")
    command.should contain("install -m 755 \"$cache\" \"$temporary\"")
    command.should contain("mv -f \"$temporary\" '/usr/local/bin/alpine.iso'")
  end
end
