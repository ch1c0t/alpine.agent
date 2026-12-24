
require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "uses staged source in the guest compiler" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      revision = "b" * 40
      source = File.join(shared, "alpine.iso", "sources", revision)
      entrypoint = File.join(source, "src", "bin", "alpine.iso.cr")
      Dir.mkdir_p(File.dirname(entrypoint))
      File.write(entrypoint, "puts \"guest source\"\n")
      marker = File.join(shared, "alpine.iso", "revision")
      File.write(marker, "#{revision}\n")
      run = Alpine::Run.new(directory)
      events = [] of String
      guest = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::ISOProvisioner.new(guest, run, nil, shared)
      config = File.join(directory, "iso.yml")
      File.write(config, "iso:\n  filename: custom.iso\n")
      provisioner.validate(config) { |_stream, _chunk| }
      command = events.join("\n")
      command.should contain("cp -R '/mnt/shared/alpine.iso/sources/")
      command.should contain("crystal build 'src/bin/alpine.iso.cr'")
    end
  end
end
