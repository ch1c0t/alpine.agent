require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "installs the APK and streams the guest-side build" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      source = File.join(directory, "iso.yml")
      File.write(source, "iso: {}\n")
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      builder = Alpine::ISOProvisioner.new(guest, run, nil, shared)

      builder.build(source) { |_stream, _chunk| }

      install = events.first
      install.should contain("alpine-iso-x86_64.apk")
      install.should contain("alpine-iso.rsa.pub")
      command = events.last
      command.should contain("alpine.iso build")
      command.should_not contain("crystal build")
      command.should_not contain("alpine-sdk")
    end
  end
end
