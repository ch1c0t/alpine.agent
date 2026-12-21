require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap do
  it "retries failures and ignores repeats after success" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      setup = SpecSupport::ConsoleSetup.new(events)
      agent = SpecSupport::GuestAgent.new(events, connected: true)
      provisioner = SpecSupport::Provisioner.new(
        events, failures_remaining: 1
      )
      bootstrap = Alpine::Agent::Bootstrap.new(
        Alpine::Run.new(directory), setup, agent, provisioner
      )

      error = expect_raises(Exception) { bootstrap.call }
      message = "Guest bootstrap failed: provisioning failed"
      error.to_s.should contain(message)
      bootstrap.state.should eq(
        Alpine::Agent::Bootstrap::State::Failed
      )
      bootstrap.call.should be_true
      bootstrap.state.should eq(
        Alpine::Agent::Bootstrap::State::Succeeded
      )
      bootstrap.call.should be_false
      provisioner.calls.should eq(2)
    end
  end
end
