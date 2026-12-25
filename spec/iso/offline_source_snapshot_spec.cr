require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::BinarySourceUpdater do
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

      source = Alpine::BinarySourceUpdater.available_source(
        binary, shared
      )
      source.should eq(snapshot)
      updater = Alpine::BinarySourceUpdater.new(
        binary, shared, snapshot
      )
      updater.update { |_| }.should eq(revision)
    end
  end
end
