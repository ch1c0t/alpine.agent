require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap do
  it "skips console setup when QGA is already connected" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      setup = SpecSupport::ConsoleSetup.new(events)
      agent = SpecSupport::GuestAgent.new(events, connected: true)
      provisioner = SpecSupport::Provisioner.new(events)
      bootstrap = Alpine::Agent::Bootstrap.new(
        Alpine::Run.new(directory), setup, agent, provisioner
      )

      bootstrap.call.should be_true
      events.should eq(["qga.connected?", "provision"])
      setup.calls.should eq(0)
    end
  end
end
