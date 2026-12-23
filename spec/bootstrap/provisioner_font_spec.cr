require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "skips setfont for an ISO configured to apply it at boot" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      ).run
      command = events.last
      command.should contain("/etc/runlevels/boot/consolefont")
      command.should contain("grep -Fqx")
      command.should contain("ter-124n.psf.gz")
    end
  end
  it "updates APK indexes before installing missing font packages" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      ).run
      command = events.last
      command.should contain("apk update && apk add font-terminus kbd")
      command.should contain(
        "setfont /usr/share/consolefonts/ter-124n.psf.gz"
      )
    end
  end
end
