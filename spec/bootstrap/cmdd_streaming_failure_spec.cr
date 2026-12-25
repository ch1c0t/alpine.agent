require "spec"
require "../../src/alpine"
require "../support/bootstrap"
require "../support/fake_binary_updater"

describe Alpine::Agent::CMDDProvisioner do
  it "flushes partial output and includes the log path on failure" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      source = SpecSupport::FakeBinaryUpdater.new(agent, shared, true)
      apk = Alpine::APKInstaller.new(agent, run, shared, nil, source)
      provisioner = Alpine::Agent::CMDDProvisioner.new(
        agent, run, nil, shared, apk
      )
      error = expect_raises(Exception) { provisioner.install }
      error.to_s.should contain(run.cmdd_build_log_path)
      File.read(run.cmdd_build_log_path).should contain("[stderr]")
    end
  end
end
