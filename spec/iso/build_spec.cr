require "spec"
require "../../src/alpine"
require "../support/bootstrap"
require "../support/fake_binary_updater"

describe Alpine::ISOProvisioner do
  it "builds the Agent-signed package before running the ISO build" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      cache = Alpine::PackageCache.new(shared, "3.25.1", "x86_64")
      apk = File.join(cache.host_directory, "alpine-iso-x86_64.apk")
      File.write(apk, "untrusted package")
      File.write(File.join(cache.host_directory,
        "alpine-iso.rsa.pub"), "untrusted key")
      source_path = File.join(directory, "iso.yml")
      content = "iso: {}\n"
      File.write(source_path, content)
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      updater = SpecSupport::FakeBinaryUpdater.new(guest, shared)
      installer = Alpine::APKInstaller.new(
        guest, run, shared, cache, updater
      )
      builder = Alpine::ISOProvisioner.new(
        guest, run, cache, shared, installer
      )
      builder.build(source_path) { |_stream, _chunk| }
      updater.names.should eq(["alpine.iso"])
      events.last.should contain("alpine.iso build")
    end
  end
end
