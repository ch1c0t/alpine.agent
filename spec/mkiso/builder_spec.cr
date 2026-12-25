require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::MKISOBuilder do
  it "validates, builds in the guest, and copies the ISO to the host" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      run = Alpine::Run.new(directory)
      stage = File.join(shared, "alpine", "mkiso", run.id)
      stage = File.join(stage, "image.iso")
      guest = SpecSupport::GuestAgent.new([] of String,stage_path:stage)
      installer = SpecSupport.apk_installer(guest, run, shared)
      provisioner = Alpine::ISOProvisioner.new(
        guest, run, nil, shared, installer
      )
      config = File.join(directory, "iso.yml")
      File.write(config, "iso:\n  filename: custom.iso\n")
      destination = File.join(directory, "host.iso")
      statuses = [] of String

      Alpine::MKISOBuilder.new(run, provisioner).run(
        config, destination
      ) { |status| statuses << status }

      File.read(destination).should eq("fake ISO")
      statuses.join.should contain("ISO saved")
      File.read(File.join(run.directory, "mkiso-build.log"))
        .should contain("[stdout]")
    end
  end
end
