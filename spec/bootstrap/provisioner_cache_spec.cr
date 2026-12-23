require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::CMDDProvisioner do
  it "uses the shared APK cache for static build dependencies" do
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
      command.should contain("--cache-dir #{cache.guest_directory}")
      command.should contain("binutils")
      command.should contain("gc-static")
      command.should contain("pcre2-static")
      command.should contain("yaml-static")
    end
  end
end
