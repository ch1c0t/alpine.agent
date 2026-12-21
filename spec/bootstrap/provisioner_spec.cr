require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "sets the font before copying and enabling the host cmdd binary" do
    SpecSupport.with_state_directory do |shared|
      Dir.mkdir(shared)
      events = [] of String
      agent = SpecSupport::GuestAgent.new(events)
      run = Alpine::Run.new("#{shared}/run-state")
      File.tempfile("cmdd") do |source|
        source.print("host cmdd binary")
        source.flush
        File.chmod(source.path, 0o700)
        provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
          agent, run, nil, shared, source.path
        )
        provisioner.run
        events.should eq([
          "qga.execute:apk add font-terminus kbd",
          "qga.execute:setfont #{Alpine::GuestConsole.font_path(24)}",
          "qga.execute:cp /mnt/shared/alpine/bin/cmdd " +
            "/usr/local/bin/cmdd",
          "qga.execute:chmod 755 /usr/local/bin/cmdd",
        ])
        staged = File.join(shared, Alpine::CMDD::SHARED_RELATIVE_PATH)
        File.read(staged).should eq("host cmdd binary")
        Process.run("test", ["-x", staged]).success?.should be_true
      end
    end
  end
end
