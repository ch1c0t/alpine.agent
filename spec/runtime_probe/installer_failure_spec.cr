require "spec"
require "../../src/alpine"
require "../support/bootstrap"
require "../support/fake_binary_updater"

describe Alpine::RuntimeProbeInstaller do
  it "retains source-build output when compilation fails" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      run = Alpine::Run.new(directory)
      events = [] of String
      guest = SpecSupport::GuestAgent.new(events)
      source = SpecSupport::FakeBinaryUpdater.new(guest, shared, true)
      apk = Alpine::APKInstaller.new(guest, run, shared, nil, source)
      installer = Alpine::RuntimeProbeInstaller.new(
        guest, run, shared, apk
      )
      error = expect_raises(Exception) do
        installer.install { |_stream, _chunk| }
      end
      error.to_s.should contain(installer.log_path)
      log = File.read(installer.log_path)
      log.should contain("built alpine-runtime-probe from main")
      log.should contain("partial build output")
      log.should contain("build failed")
    end
  end
end
