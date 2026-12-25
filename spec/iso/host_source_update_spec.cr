require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::BinarySourceUpdater do
  it "stages source for each configured binary" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      binaries = [Alpine::CMDD::BINARY, Alpine::ISOProvisioner::BINARY]
      binaries.each do |binary|
        source = File.join(directory, binary.name)
        target = File.join(source, binary.target)
        Dir.mkdir_p(File.dirname(target))
        Dir.mkdir_p(File.join(source, ".git"))
        File.write(target, "puts \"updated working tree\"\n")
        updater = Alpine::BinarySourceUpdater.new(
          binary, shared, source
        )
        revision = updater.update { |_| }
        staged = File.join(
          shared, "alpine", "bin", "sources", binary.name, revision
        )
        staged_target = File.join(staged, binary.target)
        File.read(staged_target).should contain("updated working tree")
      end
    end
  end

  it "reuses staged source snapshots without a Git checkout" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      binary = Alpine::CMDD::BINARY
      content = "puts \"cached source\"\n"
      relative = binary.target
      revision = Digest::SHA256.hexdigest(
        "#{relative}\0#{content}\0"
      )[0, 40]
      snapshot = File.join(
        shared, "alpine", "bin", "sources", binary.name, revision
      )
      target = File.join(snapshot, relative)
      Dir.mkdir_p(File.dirname(target))
      File.write(target, content)

      found = Alpine::BinarySourceUpdater.latest_snapshot(
        binary, shared
      )
      found.should eq(snapshot)
      updater = Alpine::BinarySourceUpdater.new(
        binary, shared, snapshot
      )
      updater.update { |_| }.should eq(revision)
    end
  end
end
