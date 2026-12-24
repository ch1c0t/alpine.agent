require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::BinaryUpdater do
  it "builds a staged source snapshot inside the guest" do
    SpecSupport.with_state_directory do |directory|
      source = File.join(directory, "cmdd")
      target = File.join(source, Alpine::CMDD::BINARY.target)
      Dir.mkdir_p(File.dirname(target))
      Dir.mkdir_p(File.join(source, ".git"))
      File.write(target, "puts \"guest source\"\n")
      shared = File.join(directory, "shared")
      events = [] of String
      guest = SpecSupport::GuestAgent.new(events)
      updater = Alpine::BinaryUpdater.new(guest, nil, shared)
      revision = updater.update(
        Alpine::CMDD::BINARY, source
      ) { |_, _| }
      revision.should match(/\A[0-9a-f]{40}\z/)
      command = events.join("\n")
      command.should contain(
        "cp -R '/mnt/shared/alpine/bin/sources/cmdd/"
      )
      command.should contain("crystal build 'src/bin/cmdd.cr'")
    end
  end
end
