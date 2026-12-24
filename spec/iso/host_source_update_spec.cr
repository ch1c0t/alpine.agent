
require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::ISOSourceUpdater do
  it "stages a working tree for guest-side compilation without building on the host" do
    SpecSupport.with_state_directory do |directory|
      Dir.mkdir_p(directory)
      source = File.join(directory, "alpine.iso")
      shared = File.join(directory, "shared")
      entrypoint = File.join(source, "src", "bin", "alpine.iso.cr")
      Dir.mkdir_p(File.dirname(entrypoint))
      File.write(entrypoint, "puts \"original\"\n")

      commands = [
        ["init"],
        ["config", "user.name", "Alpine ISO Spec"],
        ["config", "user.email", "alpine-iso-spec@example.invalid"],
        ["add", "."],
        ["commit", "-m", "initial source"],
      ]
      commands.each do |arguments|
        Process.run("git", arguments, chdir: source)
          .success?.should be_true
      end

      File.write(entrypoint, "puts \"updated working tree\"\n")
      output = IO::Memory.new
      updater = Alpine::ISOSourceUpdater.new(shared, source)
      revision = updater.update { |chunk| output << chunk }

      revision.should match(/\A[0-9a-f]{40}\z/)
      staged = File.join(shared, "alpine.iso", "sources", revision)
      File.read(File.join(staged, "src", "bin", "alpine.iso.cr"))
        .should contain("updated working tree")
      File.exists?(File.join(staged, ".git")).should be_false
      File.read(File.join(shared, "alpine.iso", "revision"))
        .strip.should eq(revision)
      File.exists?(
        File.join(shared, "alpine.iso", "bin", "alpine.iso")
      ).should be_false
      output.to_s.should contain("guest-side compilation")
    end
  end
end
