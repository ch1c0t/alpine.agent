require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "transfers configuration and validates the installed builder" do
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
      events.first.should contain("alpine-iso-x86_64.apk")
      command = events.last
      command.should contain("alpine.iso validate")
      command.should_not contain("git -C")
      command.should_not contain("crystal build")
      command.should_not contain("shards install")
      output.join.should contain("cmdd build output")
    end
  end
end
