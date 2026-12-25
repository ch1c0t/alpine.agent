require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "compiles the staged ISO snapshot inside the guest" do
    pinned = Alpine::ISOProvisioner::BINARY
    revision = "a" * 40
    source = "/mnt/shared/alpine/bin/sources/"
    source += "alpine.iso/#{revision}"
    binary = Alpine::Binary.new(
      name: pinned.name,
      package_name: pinned.package_name,
      repository: pinned.repository,
      revision: revision,
      target: pinned.target,
      install_path: pinned.install_path,
      packages: pinned.packages,
      source_path: source
    )
    command = Alpine::BinaryBuilder.new(
      binary, nil, "agent-key-id"
    ).command
    command.should contain("cp -R '#{source}/.'")
    command.should contain("crystal build 'src/bin/alpine.iso.cr'")
    command.should_not contain("git -C")
    command.should_not contain("apk --sign-key")
  end
end
