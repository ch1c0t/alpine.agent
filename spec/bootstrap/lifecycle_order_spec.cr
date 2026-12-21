require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap do
  it "runs console setup, QGA handoff, then provisioning" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      setup = SpecSupport::ConsoleSetup.new(events)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = SpecSupport::Provisioner.new(events)
      bootstrap = Alpine::Agent::Bootstrap.new(
        run, setup, agent, provisioner
      )

      bootstrap.call.should be_true
      events.should eq([
        "qga.connected?", "console", "qga.wait",
        "qga.execute:true", "provision",
      ])
      bootstrap.state.should eq(
        Alpine::Agent::Bootstrap::State::Succeeded
      )
      bootstrap.provisioned?.should be_true
    end
  end
end
