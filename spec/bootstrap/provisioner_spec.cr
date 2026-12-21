require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "installs console tools and applies the 24px font" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      agent = SpecSupport::GuestAgent.new(events)
      run = Alpine::Run.new(directory)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )

      provisioner.run
      events.should eq([
        "qga.execute:apk add font-terminus kbd",
        "qga.execute:setfont #{Alpine::GuestConsole.font_path(24)}",
      ])
    end
  end
end
