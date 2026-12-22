require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::CMDDProvisioner do
  it "flushes partial output and includes the log path on failure" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events, false, "build failed")
      provisioner = Alpine::Agent::CMDDProvisioner.new(
        agent, run, nil, directory
      )
      error = expect_raises(Exception) { provisioner.install }
      error.to_s.should contain(run.cmdd_build_log_path)
      output = File.read(run.cmdd_build_log_path)
      output.should contain("[stdout] partial")
    end
  end
end
