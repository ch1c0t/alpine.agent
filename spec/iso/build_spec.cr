require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "installs native tools and streams the guest-side ISO build" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      source = File.join(directory, "iso.yml")
      File.write(source, "iso: {}\n")
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      builder = Alpine::ISOProvisioner.new(guest, run, nil, shared)

      builder.build(source) { |_stream, _chunk| }

      command = events.last
      command.should contain("apk add --no-cache alpine-sdk alpine-conf")
      command.should contain("grub-efi mtools squashfs-tools")
      command.should contain("ruby-bundler")
      command.should contain("bundle exec bgem")
      guest_config = "/mnt/shared/alpine/iso/#{run.id}/config.yml"
      expected = "alpine.iso build '#{guest_config}'"
      command.should contain(expected)
    end
  end
end
