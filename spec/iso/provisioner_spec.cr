require "spec"
require "../../src/alpine"
require "../support/bootstrap"
require "../support/fake_binary_updater"

describe Alpine::ISOProvisioner do
  it "builds from main when the cached APK is absent" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      source = File.join(directory, "iso.yml")
      content = "iso:\n  filename: custom.iso\n"
      File.write(source, content)
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      updater = SpecSupport::FakeBinaryUpdater.new(guest, shared)
      apk = Alpine::APKInstaller.new(guest, run, shared, nil, updater)
      builder = Alpine::ISOProvisioner.new(guest, run, nil, shared, apk)
      output = [] of String
      builder.validate(source) { |_stream, chunk| output << chunk }
      relative = File.join("alpine", "iso", run.id, "config.yml")
      File.read(File.join(shared, relative)).should eq(content)
      updater.names.should eq(["alpine.iso"])
      events.last.should contain("alpine.iso validate")
      output.join.should contain("built alpine.iso from main")
    end
  end
end
