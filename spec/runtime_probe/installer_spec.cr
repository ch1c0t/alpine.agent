require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::RuntimeProbeInstaller do
  it "stages source, installs the binary, and saves output" do
    SpecSupport.with_state_directory do |directory|
      source = File.join(directory, "source")
      Dir.mkdir_p(File.join(source, "src"))
      File.write(File.join(source, "src", "main.rs"), "fn main() {}")
      File.write(File.join(source, "build-alpine-runtime-probe.sh"), "")
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      installer = Alpine::RuntimeProbeInstaller.new(
        guest, run, shared, source
      )
      installer.install { |_stream, _chunk| }
      staged = File.join(shared, "alpine", "runtime-probe", run.id)
      staged_source = File.join(staged, "source", "src", "main.rs")
      File.read(staged_source).should eq("fn main() {}")
      log = File.read(installer.log_path)
      log.should contain("cmdd build ")
      log.should contain("output")
      log.should contain("cmdd build diag")
      log.should contain("nostics")
      events.last.should contain("build-alpine-runtime-probe.sh")
    end
  end
end
