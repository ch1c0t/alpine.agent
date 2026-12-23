require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "checks source, compiler, definition, and checksum" do
    binary = Alpine::ISOProvisioner::BINARY
    command = Alpine::BinaryBuilder.new(binary, nil).command

    command.should contain("format: 1")
    command.should contain("source: #{binary.revision}")
    command.should contain("architecture: $(uname -m)")
    command.should contain("definition: #{binary.fingerprint}")
    command.should contain("compiler: $compiler_version")
    command.should contain("sha256sum -c")
  end
end
