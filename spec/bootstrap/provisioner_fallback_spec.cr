require "spec"
require "../../src/alpine"
require "../support/bootstrap"
require "../support/fake_binary_updater"

describe Alpine::Agent::CMDDProvisioner do
  it "builds cmdd from main when no signed APK is cached" do
    SpecSupport.with_state_directory do |directory|
      cache = Alpine::PackageCache.new(directory, "3.25.1", "x86_64")
      events = [] of String
      agent = SpecSupport::GuestAgent.new(events)
      run = Alpine::Run.new(directory)
      source = SpecSupport::FakeBinaryUpdater.new(agent, directory)
      apk = Alpine::APKInstaller.new(
        agent, run, directory, cache, source
      )
      installer = Alpine::Agent::CMDDProvisioner.new(
        agent, run, cache, directory, apk
      )
      installer.install
      source.names.should eq(["cmdd"])
      log = File.read(run.cmdd_build_log_path)
      log.should contain("built cmdd from main")
    end
  end
end
