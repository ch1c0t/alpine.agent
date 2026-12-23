require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "uses boot-time font configuration when the ISO provides it" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )
      provisioner.run
      events.size.should eq(2)
      events[0].should contain("mount -t 9p")
      events[1].should contain(
        "grep -Fqx 'consolefont=\"ter-124n.psf.gz\"'"
      )
      events[1].should contain("/etc/runlevels/boot/consolefont")
      events[1].should contain("setfont")
      File.read(run.cmdd_build_log_path).should be_empty
    end
  end

  it "refreshes APK indexes before installing fonts on stock ISOs" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )
      provisioner.run
      command = events.last
      command.should contain("apk info -e font-terminus")
      command.should contain("apk info -e kbd")
      command.should contain("apk update && apk add font-terminus kbd")
      command.should contain(
        "setfont /usr/share/consolefonts/ter-124n.psf.gz"
      )
    end
  end
end
