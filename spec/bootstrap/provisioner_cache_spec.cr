require "spec"
require "../../src/alpine"
require "../support/bootstrap"
require "../support/fake_binary_updater"

describe Alpine::Agent::CMDDProvisioner do
  it "ignores external APKs and builds an Agent-signed package" do
    SpecSupport.with_state_directory do |directory|
      cache = Alpine::PackageCache.new(directory, "3.25.1", "x86_64")
      apk = File.join(cache.host_directory, "cmdd-x86_64.apk")
      File.write(apk, "untrusted package")
      File.write(File.join(cache.host_directory, "cmdd.rsa.pub"), "key")
      events = [] of String
      agent = SpecSupport::GuestAgent.new(events)
      run = Alpine::Run.new(directory)
      source = SpecSupport::FakeBinaryUpdater.new(agent, directory)
      installer = Alpine::APKInstaller.new(
        agent, run, directory, cache, source
      )
      provisioner = Alpine::Agent::CMDDProvisioner.new(
        agent, run, cache, directory, installer
      )
      provisioner.install
      source.names.should eq(["cmdd"])
      log = File.read(run.cmdd_build_log_path)
      log.should contain("Building Agent-signed APK")
      log.should contain("built cmdd from main")
      events.join.should_not contain(apk)
    end
  end
end
