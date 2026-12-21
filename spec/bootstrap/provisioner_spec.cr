require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "installs cmdd after applying the 24px font" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      agent = SpecSupport::GuestAgent.new(events)
      run = Alpine::Run.new(directory)
      File.tempfile("cmdd") do |source|
        source.print("host cmdd binary")
        source.flush
        provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
          agent, run, nil, source.path
        )
        provisioner.run
        events[0, 2].should eq([
          "qga.execute:apk add font-terminus kbd",
          "qga.execute:setfont #{Alpine::GuestConsole.font_path(24)}",
        ])
        events[2].should start_with("qga.copy_file:#{source.path}:")
        events[3].should start_with("qga.execute:chmod 755 ")
        events[3].should contain(" && mv -f ")
        events[3].should end_with("/usr/local/bin/cmdd")
      end
    end
  end
end
