require "spec"
require "../../src/alpine"
require "../support/bootstrap"
require "../support/fake_binary_updater"

describe Alpine::RuntimeProbeInstaller do
  it "builds the Agent-signed package from main" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      run = Alpine::Run.new(directory)
      events = [] of String
      guest = SpecSupport::GuestAgent.new(events)
      source = SpecSupport::FakeBinaryUpdater.new(guest, shared)
      apk = Alpine::APKInstaller.new(guest, run, shared, nil, source)
      installer = Alpine::RuntimeProbeInstaller.new(
        guest, run, shared, apk
      )
      installer.install { |_stream, _chunk| }
      source.names.should eq(["alpine-runtime-probe"])
      installer.binary_path.should eq("/usr/bin/alpine-runtime-probe")
      log = File.read(installer.log_path)
      log.should contain("Building Agent-signed APK")
      log.should contain("built alpine-runtime-probe from main")
    end
  end
end
