require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::RuntimeProbeInstaller do
  it "retains output and reports the shared log on failure" do
    SpecSupport.with_state_directory do |directory|
      source = File.join(directory, "source")
      Dir.mkdir_p(File.join(source, "src"))
      File.write(File.join(source, "src", "main.rs"), "fn main() {}")
      File.write(File.join(source, "build-alpine-runtime-probe.sh"), "")
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      run = Alpine::Run.new(directory)
      events = [] of String
      guest = SpecSupport::GuestAgent.new(events, false, "build failed")
      installer = Alpine::RuntimeProbeInstaller.new(
        guest, run, shared, source
      )
      error = expect_raises(Exception) do
        installer.install { |_stream, _chunk| }
      end
      error.to_s.should contain(installer.log_path)
      log = File.read(installer.log_path)
      log.should contain("partial")
      log.should contain("build failed")
    end
  end
end
