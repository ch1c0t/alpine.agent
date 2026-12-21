require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "writes complete lines with one stream prefix" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )
      provisioner.run
      output = File.read(run.cmdd_build_log_path)
      expected = "[stdout] cmdd build output\n"
      expected += "[stderr] cmdd build diagnostics\n"
      expected += "[stdout] partial\n"
      output.should eq(expected)
      events_log = File.read(run.bootstrap_log_path)
      events_log.should_not contain("build output")
    end
  end
end
