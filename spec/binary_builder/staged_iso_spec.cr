
require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "compiles a staged snapshot inside the guest" do
    pinned = Alpine::ISOProvisioner::BINARY
    revision = "a" * 40
    binary = Alpine::Binary.new(
      name: pinned.name,
      repository: pinned.repository,
      revision: revision,
      target: pinned.target,
      install_path: pinned.install_path,
      packages: pinned.packages,
      source_path: "/mnt/shared/alpine.iso/sources/#{revision}"
    )
    command = Alpine::BinaryBuilder.new(binary, nil).command
    command.should contain(
      "cp -R '/mnt/shared/alpine.iso/sources/#{revision}/.' \"$work\""
    )
    command.should contain("crystal build 'src/bin/alpine.iso.cr'")
    command.should_not contain("git -C \"$work\" fetch")
  end
end
