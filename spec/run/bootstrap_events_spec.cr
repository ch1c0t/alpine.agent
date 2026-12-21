require "spec"
require "json"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::Run do
  it "records bootstrap events and guest-console OCR" do
    SpecSupport.with_state_directory do |directory|
      run = Alpine::Run.new(directory)
      run.bootstrap_started
      run.bootstrap_step("setup-interfaces -ar") { nil }
      transcript = "network setup complete\nlocalhost:~#"
      run.record_guest_console_ocr("setup-interfaces -ar", transcript)
      run.bootstrap_succeeded

      lines = File.read(run.bootstrap_log_path).lines
      events = lines.map { |line| JSON.parse(line).as_h["event"].as_s }
      events.should eq([
        "started", "step_started", "step_succeeded", "succeeded",
      ])
      output = File.read(run.ocr_log_path)
      output.should contain("setup-interfaces -ar")
      output.should contain("network setup complete")
    end
  end
end
