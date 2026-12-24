require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "transfers configuration and validates it in the guest" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      source = File.join(directory, "iso.yml")
      content = "iso:\n  filename: custom.iso\n"
      File.write(source, content)
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      builder = Alpine::ISOProvisioner.new(guest, run, nil, shared)
      output = [] of String

      builder.validate(source) { |_stream, chunk| output << chunk }

      relative = File.join("alpine", "iso", run.id, "config.yml")
      File.read(File.join(shared, relative)).should eq(content)
      command = events.last
      command.should contain("alpine.iso validate")
      command.should contain("git -C \"$work\" fetch --depth 1")
      command.should contain("src/bin/alpine.iso.cr")
      command.should_not contain("bundle")
      command.should_not contain("ruby")
      command.should_not contain("shards install")
      output.join.should contain("cmdd build output")
    end
  end
end


describe Alpine::ISOProvisioner do
  it "builds the currently staged source inside the Alpine guest" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      revision = "b" * 40
      source = File.join(shared, "alpine.iso", "sources", revision)
      entrypoint = File.join(source, "src", "bin", "alpine.iso.cr")
      Dir.mkdir_p(File.dirname(entrypoint))
      File.write(entrypoint, "puts \"guest source\"\n")
      File.write(File.join(shared, "alpine.iso", "revision"), "#{revision}\n")

      run = Alpine::Run.new(directory)
      events = [] of String
      guest = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::ISOProvisioner.new(guest, run, nil, shared)
      config = File.join(directory, "iso.yml")
      File.write(config, "iso:\n  filename: custom.iso\n")

      provisioner.validate(config) { |_stream, _chunk| }

      command = events.join("\n")
      command.should contain(
        "cp -R '/mnt/shared/alpine.iso/sources/#{revision}/.' \"$work\""
      )
      command.should contain("crystal build 'src/bin/alpine.iso.cr'")
      command.should contain("--release --static --no-debug")
      command.should_not contain("host-updated alpine.iso")
    end
  end
end
