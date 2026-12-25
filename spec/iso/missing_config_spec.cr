require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "rejects a missing configuration before contacting the guest" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      installer = SpecSupport.apk_installer(guest, run, directory)
      builder = Alpine::ISOProvisioner.new(
        guest, run, nil, directory, installer
      )
      missing = File.join(directory, "missing.yml")

      expect_raises(Exception, "YAML file not found") do
        builder.validate(missing) { |_stream, _chunk| }
      end
      events.should be_empty
    end
  end
end
