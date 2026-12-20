require "spec"
require "../src/logger"
require "../src/alpine"

private class FakeConsoleSetup < Alpine::Agent::Bootstrap::ConsoleSetup
  getter calls = 0
  @events : Array(String)
  @failure : String?
  @started : Channel(Nil)?
  @release : Channel(Nil)?

  def initialize(
    @events : Array(String),
    @failure : String? = nil,
    @started : Channel(Nil)? = nil,
    @release : Channel(Nil)? = nil
  )
  end

  def run : Nil
    @calls += 1
    @events << "console"
    @started.try(&.send(nil))
    @release.try(&.receive)
    raise @failure.not_nil! if @failure
  end

  def latest_ocr_text : String
    "console diagnostics"
  end
end

private class FakeGuestAgent < Alpine::Agent::Bootstrap::GuestAgent
  @events : Array(String)
  @connected : Bool
  @wait_failure : String?
  @execute_failure : String?

  def initialize(
    @events : Array(String),
    @connected : Bool = false,
    @wait_failure : String? = nil,
    @execute_failure : String? = nil
  )
  end

  def connected? : Bool
    @events << "qga.connected?"
    @connected
  end

  def wait_until_connected(timeout : Time::Span) : Nil
    @events << "qga.wait"
    raise @wait_failure.not_nil! if @wait_failure
    @connected = true
  end

  def execute(command : String, timeout : Time::Span = 30.seconds) : Nil
    @events << "qga.execute:#{command}"
    raise @execute_failure.not_nil! if @execute_failure
  end
end

private class FakeProvisioner < Alpine::Agent::Bootstrap::Provisioner
  getter calls = 0
  @events : Array(String)
  @failures_remaining : Int32

  def initialize(@events : Array(String), @failures_remaining : Int32 = 0)
  end

  def run : Nil
    @calls += 1
    @events << "provision"
    if @failures_remaining > 0
      @failures_remaining -= 1
      raise "provisioning failed"
    end
  end
end

private def with_bootstrap_run(&block : Alpine::Run ->)
  File.tempfile("alpine-agent-bootstrap") do |temporary_file|
    state_directory = "#{temporary_file.path}.state"
    begin
      yield Alpine::Run.new(state_directory)
    ensure
      latest_path = File.join(state_directory, "latest")
      File.delete(latest_path) if File.symlink?(latest_path)

      Dir.glob(File.join(state_directory, "**", "*")).sort_by { |path| -path.size }.each do |path|
        if File.file?(path)
          File.delete(path)
        elsif Dir.exists?(path)
          Dir.delete(path)
        end
      end
      Dir.delete(state_directory) if Dir.exists?(state_directory)
    end
  end
end

describe Alpine::Agent::Bootstrap do
  it "runs console setup, waits for QGA, verifies command execution, then provisions" do
    with_bootstrap_run do |run|
      events = [] of String
      console_setup = FakeConsoleSetup.new(events)
      guest_agent = FakeGuestAgent.new(events)
      provisioner = FakeProvisioner.new(events)
      bootstrap = Alpine::Agent::Bootstrap.new(run, console_setup, guest_agent, provisioner)

      bootstrap.call.should be_true
      events.should eq([
        "qga.connected?",
        "console",
        "qga.wait",
        "qga.execute:true",
        "provision",
      ])
      bootstrap.state.should eq(Alpine::Agent::Bootstrap::State::Succeeded)
      bootstrap.provisioned?.should be_true
    end
  end

  it "skips console setup and the handoff when QGA is already connected" do
    with_bootstrap_run do |run|
      events = [] of String
      console_setup = FakeConsoleSetup.new(events)
      guest_agent = FakeGuestAgent.new(events, connected: true)
      provisioner = FakeProvisioner.new(events)
      bootstrap = Alpine::Agent::Bootstrap.new(run, console_setup, guest_agent, provisioner)

      bootstrap.call.should be_true
      events.should eq(["qga.connected?", "provision"])
      console_setup.calls.should eq(0)
    end
  end

  it "records console setup failures and does not attempt later stages" do
    with_bootstrap_run do |run|
      events = [] of String
      console_setup = FakeConsoleSetup.new(events, "network setup failed")
      guest_agent = FakeGuestAgent.new(events)
      provisioner = FakeProvisioner.new(events)
      bootstrap = Alpine::Agent::Bootstrap.new(run, console_setup, guest_agent, provisioner)

      error = expect_raises(Exception) { bootstrap.call }
      error.to_s.should contain("Guest bootstrap failed: network setup failed")
      error.to_s.should contain("Guest console: console diagnostics")
      events.should eq(["qga.connected?", "console"])
      bootstrap.state.should eq(Alpine::Agent::Bootstrap::State::Failed)

      metadata = JSON.parse(File.read(run.metadata_path)).as_h
      metadata["bootstrap_status"].as_s.should eq("failed")
      metadata["bootstrap_error"].as_s.should contain("network setup failed")
    end
  end

  it "allows a failed provisioning attempt to be retried but ignores a successful repeat" do
    with_bootstrap_run do |run|
      events = [] of String
      console_setup = FakeConsoleSetup.new(events)
      guest_agent = FakeGuestAgent.new(events, connected: true)
      provisioner = FakeProvisioner.new(events, failures_remaining: 1)
      bootstrap = Alpine::Agent::Bootstrap.new(run, console_setup, guest_agent, provisioner)

      expect_raises(Exception, "Guest bootstrap failed: provisioning failed") do
        bootstrap.call
      end
      bootstrap.state.should eq(Alpine::Agent::Bootstrap::State::Failed)

      bootstrap.call.should be_true
      bootstrap.state.should eq(Alpine::Agent::Bootstrap::State::Succeeded)
      bootstrap.call.should be_false
      provisioner.calls.should eq(2)
    end
  end

  it "rejects a concurrent bootstrap attempt without running its stages twice" do
    with_bootstrap_run do |run|
      events = [] of String
      started = Channel(Nil).new
      release = Channel(Nil).new
      console_setup = FakeConsoleSetup.new(events, started: started, release: release)
      guest_agent = FakeGuestAgent.new(events)
      provisioner = FakeProvisioner.new(events)
      bootstrap = Alpine::Agent::Bootstrap.new(run, console_setup, guest_agent, provisioner)

      result = Channel(Bool).new
      spawn { result.send(bootstrap.call) }
      started.receive

      bootstrap.state.should eq(Alpine::Agent::Bootstrap::State::Running)
      bootstrap.call.should be_false

      release.send(nil)
      result.receive.should be_true
      console_setup.calls.should eq(1)
      provisioner.calls.should eq(1)
    end
  end
end

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "applies the 24px Terminus font after installing console tools" do
    with_bootstrap_run do |run|
      events = [] of String
      guest_agent = FakeGuestAgent.new(events)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(guest_agent, run, nil)

      provisioner.run

      events.should eq([
        "qga.execute:apk add font-terminus kbd",
        "qga.execute:setfont #{Alpine::GuestConsole.font_path(24)}",
      ])
    end
  end
end
