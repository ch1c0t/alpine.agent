require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::RuntimeProbeInstaller do
  it "installs the signed APK and saves streamed output" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      installer = Alpine::RuntimeProbeInstaller.new(
        guest, run, shared
      )
      installer.install { |_stream, _chunk| }
      events.first.should contain("alpine-runtime-probe.rsa.pub")
      events.first.should contain("alpine-runtime-probe-x86_64.apk")
      installer.binary_path.should eq("/usr/bin/alpine-runtime-probe")
      log = File.read(installer.log_path)
      log.should contain("[stdout] cmdd build ")
      log.should contain("output")
      log.should contain("[stderr] cmdd build diag")
      log.should contain("nostics")
    end
  end
end
