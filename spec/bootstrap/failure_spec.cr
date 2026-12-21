require "spec"
require "json"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap do
  it "records setup failures and stops later stages" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      setup = SpecSupport::ConsoleSetup.new(events, "network failed")
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = SpecSupport::Provisioner.new(events)
      bootstrap = Alpine::Agent::Bootstrap.new(
        run, setup, agent, provisioner
      )

      error = expect_raises(Exception) { bootstrap.call }
      error.to_s.should contain("Guest bootstrap failed: network failed")
      error.to_s.should contain("Guest console: console diagnostics")
      events.should eq(["qga.connected?", "console"])
      bootstrap.state.should eq(Alpine::Agent::Bootstrap::State::Failed)

      metadata = JSON.parse(File.read(run.metadata_path)).as_h
      metadata["bootstrap_status"].as_s.should eq("failed")
      metadata["bootstrap_error"].as_s.should contain("network failed")
    end
  end
end
