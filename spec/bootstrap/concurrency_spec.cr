require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap do
  it "rejects a concurrent attempt without running stages twice" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      started = Channel(Nil).new
      release = Channel(Nil).new
      setup = SpecSupport::ConsoleSetup.new(
        events, started: started, release: release
      )
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = SpecSupport::Provisioner.new(events)
      bootstrap = Alpine::Agent::Bootstrap.new(
        Alpine::Run.new(directory), setup, agent, provisioner
      )

      result = Channel(Bool).new
      spawn { result.send(bootstrap.call) }
      started.receive
      bootstrap.state.should eq(Alpine::Agent::Bootstrap::State::Running)
      bootstrap.call.should be_false

      release.send(nil)
      result.receive.should be_true
      setup.calls.should eq(1)
      provisioner.calls.should eq(1)
    end
  end
end
