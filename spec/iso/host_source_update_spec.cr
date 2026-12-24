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
end
