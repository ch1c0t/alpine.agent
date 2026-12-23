require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::ISOProvisioner do
  it "transfers configuration and validates it in the Alpine guest" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      source = File.join(directory, "iso.yml")
      content = "iso:\n  filename: custom.iso\n"
      File.write(source, content)
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::ISOProvisioner.new(
        guest, run, nil, shared
      )
      output = [] of String

      provisioner.validate(source) do |stream, chunk|
        output << "#{stream}:#{chunk}"
      end

      relative = File.join("alpine", "iso", run.id, "config.yml")
      File.read(File.join(shared, relative)).should eq(content)
      events.last.should contain("alpine.iso validate '/mnt/shared/#{relative}'")
      events.last.should contain("crystal build")
      events.last.should contain("--static")
      events.last.should contain(Alpine::Agent::ISOProvisioner::SOURCE_REVISION)
      output.join.should contain("cmdd build output")
    end
  end

  it "installs native build tools and streams the guest-side ISO build" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      source = File.join(directory, "iso.yml")
      File.write(source, "iso: {}\n")
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::ISOProvisioner.new(
        guest, run, nil, shared
      )

      provisioner.build(source) { |_stream, _chunk| }

      command = events.last
      command.should contain("apk add --no-cache alpine-sdk alpine-conf")
      command.should contain("grub-efi mtools squashfs-tools")
      command.should contain("alpine.iso build '/mnt/shared/alpine/iso/#{run.id}/config.yml'")
    end
  end

  it "rejects a missing configuration before contacting the guest" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      run = Alpine::Run.new(directory)
      guest = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::ISOProvisioner.new(
        guest, run, nil, directory
      )

      expect_raises(Exception, "YAML file not found") do
        provisioner.validate(File.join(directory, "missing.yml")) do |_stream, _chunk|
        end
      end
      events.should be_empty
    end
  end
end
