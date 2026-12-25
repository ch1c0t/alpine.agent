require "spec"
require "../../src/alpine"
require "../support/bootstrap"
require "../support/fake_binary_updater"

describe Alpine::Agent::CMDDProvisioner do
  it "installs a signed APK from the shared cache" do
    SpecSupport.with_state_directory do |directory|
      cache = Alpine::PackageCache.new(directory, "3.25.1", "x86_64")
      apk = File.join(cache.host_directory, "cmdd-x86_64.apk")
      File.write(apk, "apk")
      File.write(File.join(cache.host_directory, "cmdd.rsa.pub"), "key")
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
      command = events.last
      command.should contain("cmdd-x86_64.apk")
      command.should contain("/etc/apk/keys/cmdd.rsa.pub")
      source.names.should be_empty
    end
  end
end
