require "spec"
require "json"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::Run do
  it "keeps bootstrap failure distinct from host termination" do
    SpecSupport.with_state_directory do |directory|
      run = Alpine::Run.new(directory)
      run.bootstrap_started
      run.bootstrap_failed("network setup failed")
      run.finish

      metadata = JSON.parse(File.read(run.metadata_path)).as_h
      metadata["status"].as_s.should eq("completed")
      metadata["bootstrap_status"].as_s.should eq("failed")
      metadata["bootstrap_error"].as_s.should eq("network setup failed")

      line = File.read(run.bootstrap_log_path).lines.last
      event = JSON.parse(line).as_h
      event["event"].as_s.should eq("failed")
      event["message"].as_s.should eq("network setup failed")
    end
  end
end
