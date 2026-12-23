require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "prepares the shared mount" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )
      provisioner.run
      events[0].should contain("mount -t 9p")
      File.read(run.cmdd_build_log_path).should be_empty
    end
  end
end
