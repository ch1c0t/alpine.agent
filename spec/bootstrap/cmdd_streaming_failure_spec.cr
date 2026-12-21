require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "flushes partial output and includes the log path on failure" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events, false, "build failed")
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )
      error = expect_raises(Exception) { provisioner.run }
      error.to_s.should contain(
        run.cmdd_build_log_path
      )
      output = File.read(run.cmdd_build_log_path)
      output.should contain("[stdout] partial")
    end
  end
end
