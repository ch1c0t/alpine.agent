require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "performs only the basic guest bootstrap" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )
      provisioner.run
      events.size.should eq(3)
      events[0].should contain("modprobe 9pnet_virtio")
      events[1].should contain("apk info -e font-terminus")
      events[1].should contain("apk add font-terminus kbd")
      events[2].should eq(
        "qga.execute:setfont /usr/share/consolefonts/ter-124n.psf.gz"
      )
      File.read(run.cmdd_build_log_path).should be_empty
    end
  end
end
