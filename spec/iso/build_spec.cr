require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "installs native ISO tools and streams the guest-side ISO build" do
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
      command.should contain("crystal build 'src/bin/alpine.iso.cr'")
      command.should contain("alpine.iso build '/mnt/shared/alpine/iso/#{run.id}/config.yml'")
      command.should_not contain("ruby-bundler")
      command.should_not contain("bundle install")
      command.should_not contain("bundle exec bgem")
      command.should_not contain("shards install")
    end
  end
end
