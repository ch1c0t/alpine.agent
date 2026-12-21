require "spec"
require "../../src/alpine"
require "../support/bootstrap"
describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "streams both output channels to the run log" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )
      provisioner.run
      output = File.read(run.cmdd_build_log_path)
      output.should contain("[stdout] cmdd build output")
      output.should contain("[stderr] cmdd build diagnostics")
      events_log = File.read(run.bootstrap_log_path)
      events_log.should_not contain("cmdd build output")
    end
  end
  it "includes the build log path in a streaming failure" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events, false, "build failed")
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )
      error = expect_raises(Exception) { provisioner.run }
      error.message.should contain(run.cmdd_build_log_path)
      File.read(run.cmdd_build_log_path).should contain(
        "cmdd build output"
      )
    end
  end
end
