require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::ISOProvisioner do
  it "exports the guest build log to the shared run directory" do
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

      builder.build_to_shared(source) { |_stream, _chunk| }

      command = events.last
      path = "/mnt/shared/alpine/mkiso/#{run.id}/build.log"
      command.should contain("cp \"$build_log\" '#{path}'")
      command.should contain("tail -n 80 \"$build_log\"")
      command.should contain("exit \"$build_status\"")
    end
  end
end
