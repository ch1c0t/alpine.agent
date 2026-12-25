require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "builds in the guest and stages the ISO in the shared mount" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      source = File.join(directory, "iso.yml")
      File.write(source, "iso:\n  filename: custom.iso\n")
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      installer = SpecSupport.apk_installer(guest, run, shared)
      builder = Alpine::ISOProvisioner.new(
        guest, run, nil, shared, installer
      )

      staged = builder.build_to_shared(source) { |_s, _c| }
      staged.should end_with("image.iso")
      command = events.last
      command.should contain("alpine.iso build")
      command.should contain("cp -f \"$source\"")
      path = "/mnt/shared/alpine/mkiso/#{run.id}/"
      command.should contain(path + "image.iso")
    end
  end
end
