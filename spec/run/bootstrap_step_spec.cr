require "spec"
require "json"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::Run do
  it "records a failed command and re-raises its exception" do
    SpecSupport.with_state_directory do |directory|
      run = Alpine::Run.new(directory)
      error = expect_raises(Exception, "mount failed") do
        run.bootstrap_step("mount -t 9p") { raise "mount failed" }
      end
      error.message.should eq("mount failed")

      line = File.read(run.bootstrap_log_path).lines.last
      event = JSON.parse(line).as_h
      event["event"].as_s.should eq("step_failed")
      event["command"].as_s.should eq("mount -t 9p")
      event["message"].as_s.should eq("mount failed")
    end
  end
end
