require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::CMDDProvisioner do
  it "installs the package through the shared APK cache" do
    SpecSupport.with_state_directory do |directory|
      cache = Alpine::PackageCache.new(directory, "3.25.1", "x86_64")
      events = [] of String
      agent = SpecSupport::GuestAgent.new(events)
      run = Alpine::Run.new(directory)
      provisioner = Alpine::Agent::CMDDProvisioner.new(
        agent, run, cache, directory
      )
      provisioner.install
      command = events.last
      command.should contain("--cache-dir '#{cache.guest_directory}'")
      command.should contain("--cache-predownload add --upgrade")
      command.should contain("cmdd-x86_64.apk")
      command.should contain("cmdd.rsa.pub")
      command.should_not contain("crystal build")
    end
  end
end
