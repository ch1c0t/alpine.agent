require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "uses a host-staged alpine.iso executable before the fallback" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      staged = File.join(shared, "alpine.iso", "bin", "alpine.iso")
      Dir.mkdir_p(File.dirname(staged))
      File.write(staged, "host-built binary")
      run = Alpine::Run.new(directory)
      events = [] of String
      guest = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::ISOProvisioner.new(guest, run, nil, shared)
      config = File.join(directory, "iso.yml")
      File.write(config, "iso:\n  filename: custom.iso\n")

      provisioner.validate(config) { |_stream, _chunk| }

      command = events.join("\n")
      command.should contain(
        "if [ -s '/mnt/shared/alpine.iso/bin/alpine.iso' ]"
      )
      command.should contain("Using host-updated alpine.iso")
      command.should contain("cp '/mnt/shared/alpine.iso/bin/alpine.iso'")
    end
  end
end
