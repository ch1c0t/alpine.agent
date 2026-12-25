require "spec"
require "../../src/alpine"
require "../support/bootstrap"
require "../support/fake_binary_updater"

describe Alpine::Agent::CMDDProvisioner do
  it "writes complete lines with one stream prefix" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      cache = Alpine::PackageCache.new(shared, "3.25.1", "x86_64")
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      source = SpecSupport::FakeBinaryUpdater.new(
        agent, shared, false, true
      )
      apk = Alpine::APKInstaller.new(agent, run, shared, cache, source)
      provisioner = Alpine::Agent::CMDDProvisioner.new(
        agent, run, cache, shared, apk
      )
      provisioner.install
      output = File.read(run.cmdd_build_log_path)
      expected = "[stdout] Building Agent-signed APK " +
        "for cmdd from main\n"
      expected += "[stdout] cmdd build output\n"
      expected += "[stderr] cmdd build diagnostics\n"
      expected += "[stdout] partial\n"
      output.should eq(expected)
      File.read(run.bootstrap_log_path)
        .should_not contain("build output")
    end
  end
end
