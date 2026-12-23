require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "prepares the shared mount without changing the ISO font" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run
      )
      provisioner.run
      events.size.should eq(1)
      events[0].should contain("modprobe 9pnet_virtio")
      events[0].should contain("mount -t 9p")
      events[0].should_not contain("apk add")
      events[0].should_not contain("setfont")
      File.read(run.cmdd_build_log_path).should be_empty
    end
  end
end
