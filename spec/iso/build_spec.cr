require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "installs the cached APK and streams the guest-side build" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      cache = Alpine::PackageCache.new(shared, "3.25.1", "x86_64")
      apk = File.join(cache.host_directory, "alpine-iso-x86_64.apk")
      File.write(apk, "apk")
      key = File.join(cache.host_directory, "alpine-iso.rsa.pub")
      File.write(key, "key")
      source = File.join(directory, "iso.yml")
      File.write(source, "iso: {}\n")
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      builder = Alpine::ISOProvisioner.new(
        guest, run, cache, shared
      )

      builder.build(source) { |_stream, _chunk| }

      events.any?(&.includes?("alpine-iso-x86_64.apk")).should be_true
      events.any?(&.includes?("alpine-iso.rsa.pub")).should be_true
      events.last.should contain("alpine.iso build")
    end
  end
end
