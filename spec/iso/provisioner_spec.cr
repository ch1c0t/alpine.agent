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
      expected = "alpine.iso validate '/mnt/shared/#{relative}'"
      events.last.should contain(expected)
      events.last.should contain("bundle exec bgem")
      events.last.should contain("crystal build")
      events.last.should contain("--static")
      events.last.should contain(Alpine::ISOProvisioner::SOURCE_REVISION)
      output.join.should contain("cmdd build output")
    end
  end
end
