
require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::ISOSourceUpdater do
  it "stages source for guest-side compilation" do
    SpecSupport.with_state_directory do |directory|
      source = File.join(directory, "alpine.iso")
      entrypoint = File.join(source, "src", "bin", "alpine.iso.cr")
      Dir.mkdir_p(File.dirname(entrypoint))
      Dir.mkdir_p(File.join(source, ".git"))
      File.write(entrypoint, "puts \"updated working tree\"\n")
      shared = File.join(directory, "shared")
      output = IO::Memory.new
      updater = Alpine::ISOSourceUpdater.new(shared, source)
      revision = updater.update { |chunk| output << chunk }
      revision.should match(/\A[0-9a-f]{40}\z/)
      staged = File.join(shared, "alpine.iso", "sources", revision)
      File.read(File.join(staged, "src", "bin", "alpine.iso.cr"))
        .should contain("updated working tree")
      File.read(File.join(shared, "alpine.iso", "revision"))
        .strip.should eq(revision)
      output.to_s.should contain("guest-side compilation")
    end
  end
end
