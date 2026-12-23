require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "transfers configuration and validates it in the Alpine guest" do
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
      command.should contain("alpine.iso validate '/mnt/shared/#{relative}'")
      command.should contain("git -C")
      command.should contain("crystal build 'src/bin/alpine.iso.cr'")
      command.should contain("--static --no-debug")
      command.should contain(Alpine::ISOProvisioner::SOURCE_REVISION)
      command.should_not contain("bundle")
      command.should_not contain("ruby-bundler")
      command.should_not contain("shards install")
      output.join.should contain("cmdd build output")
    end
  end
end
