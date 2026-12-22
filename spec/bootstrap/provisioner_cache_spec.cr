require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::CMDDProvisioner do
  it "uses the shared APK cache for the static build tools" do
    SpecSupport.with_state_directory do |directory|
      cache = Alpine::PackageCache.new(directory, "3.25.1", "x86_64")
      events = [] of String
      agent = SpecSupport::GuestAgent.new(events)
      run = Alpine::Run.new(directory)
      provisioner = Alpine::Agent::CMDDProvisioner.new(
        agent, run, cache, directory
      )
      provisioner.install
      events.last.should contain("--cache-dir #{cache.guest_directory}")
      events.last.should contain("binutils")
      events.last.should contain("gc-static pcre2-static")
      events.last.should contain("yaml-static")
    end
  end
end
