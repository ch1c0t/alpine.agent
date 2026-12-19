require "spec"
require "json"
require "../src/logger"
require "../src/alpine"

private def with_state_directory(&block : String ->)
  File.tempfile("alpine-agent-state") do |temporary_file|
    state_directory = "#{temporary_file.path}.state"
    begin
      yield state_directory
    ensure
      latest_path = File.join(state_directory, "latest")
      File.delete(latest_path) if File.exists?(latest_path)

      runs_directory = File.join(state_directory, "runs")
      if Dir.exists?(runs_directory)
        Dir.glob(File.join(runs_directory, "*")).each do |run_directory|
          [
            File.join(run_directory, "run.json"),
            File.join(run_directory, "bootstrap.jsonl"),
            File.join(run_directory, "agent.log"),
            File.join(run_directory, "guest-console", "ocr.log"),
          ].each do |path|
            File.delete(path) if File.exists?(path)
          end

          guest_console_directory = File.join(run_directory, "guest-console")
          Dir.delete(guest_console_directory) if Dir.exists?(guest_console_directory)
          Dir.delete(run_directory) if Dir.exists?(run_directory)
        end
        Dir.delete(runs_directory)
      end

      Dir.delete(state_directory) if Dir.exists?(state_directory)
    end
  end
end

describe Alpine::Run do
  describe ".state_directory" do
    it "uses XDG_STATE_HOME when it is absolute" do
      Alpine::Run.state_directory("/home/example/.state", "/home/example").should eq(
        "/home/example/.state/alpine.agent"
      )
    end

    it "ignores a relative XDG_STATE_HOME and uses the home state directory" do
      Alpine::Run.state_directory("relative/state", "/home/example").should eq(
        "/home/example/.local/state/alpine.agent"
      )
    end
  end

  it "creates a unique private directory for each invocation and updates latest" do
    with_state_directory do |state_directory|
      first = Alpine::Run.new(state_directory)
      second = Alpine::Run.new(state_directory)

      first.id.should_not eq(second.id)
      Dir.exists?(first.directory).should be_true
      Dir.exists?(second.directory).should be_true
      File.exists?(first.agent_log_path).should be_true
      File.exists?(second.agent_log_path).should be_true
      File.readlink(File.join(state_directory, "latest")).should eq(
        File.join("runs", second.id)
      )

      metadata = JSON.parse(File.read(second.metadata_path)).as_h
      metadata["run_id"].as_s.should eq(second.id)
      metadata["status"].as_s.should eq("running")
      metadata["bootstrap_status"].as_s.should eq("pending")
      metadata["host_pid"].as_i.should eq(Process.pid)
    end
  end

  it "records boot source, bootstrap events, completion status, and guest-console OCR" do
    with_state_directory do |state_directory|
      run = Alpine::Run.new(state_directory)
      run.set_boot_source("/images/alpine-virt-3.25.1-x86_64.iso", [] of String)
      run.bootstrap_started
      run.bootstrap_step("setup-interfaces -ar") { nil }
      run.record_guest_console_ocr("setup-interfaces -ar", "network setup complete\nlocalhost:~#")
      run.bootstrap_succeeded
      run.finish

      metadata = JSON.parse(File.read(run.metadata_path)).as_h
      metadata["iso_path"].as_s.should eq("/images/alpine-virt-3.25.1-x86_64.iso")
      metadata["disk_paths"].as_a.should be_empty
      metadata["status"].as_s.should eq("completed")
      metadata["bootstrap_status"].as_s.should eq("succeeded")
      metadata["finished_at"].as_s.should_not be_empty

      events = File.read(run.bootstrap_log_path).lines.map do |line|
        JSON.parse(line).as_h["event"].as_s
      end
      events.should eq(["started", "step_started", "step_succeeded", "succeeded"])

      transcript = File.read(run.ocr_log_path)
      transcript.should contain("setup-interfaces -ar")
      transcript.should contain("network setup complete")
    end
  end

  it "persists formatted application logs in the run directory" do
    with_state_directory do |state_directory|
      run = Alpine::Run.new(state_directory)

      Logger.attach_file(run.agent_log_path)
      begin
        Log.info { "persistent agent log entry" }
      ensure
        Logger.detach_file
      end

      File.read(run.agent_log_path).should contain("persistent agent log entry")
    end
  end

  it "records the failing bootstrap command and re-raises its exception" do
    with_state_directory do |state_directory|
      run = Alpine::Run.new(state_directory)
      error = expect_raises(Exception, "mount failed") do
        run.bootstrap_step("mount -t 9p") do
          raise "mount failed"
        end
      end

      error.message.should eq("mount failed")
      event = JSON.parse(File.read(run.bootstrap_log_path).lines.last).as_h
      event["event"].as_s.should eq("step_failed")
      event["command"].as_s.should eq("mount -t 9p")
      event["message"].as_s.should eq("mount failed")
    end
  end

  it "keeps a failed bootstrap distinct from a normally terminated host run" do
    with_state_directory do |state_directory|
      run = Alpine::Run.new(state_directory)
      run.bootstrap_started
      run.bootstrap_failed("network setup failed")
      run.finish

      metadata = JSON.parse(File.read(run.metadata_path)).as_h
      metadata["status"].as_s.should eq("completed")
      metadata["bootstrap_status"].as_s.should eq("failed")
      metadata["bootstrap_error"].as_s.should eq("network setup failed")

      event = JSON.parse(File.read(run.bootstrap_log_path).lines.last).as_h
      event["event"].as_s.should eq("failed")
      event["message"].as_s.should eq("network setup failed")
    end
  end
end
