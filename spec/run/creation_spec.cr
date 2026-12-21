require "spec"
require "json"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::Run do
  it "creates unique private directories and updates latest" do
    SpecSupport.with_state_directory do |directory|
      first = Alpine::Run.new(directory)
      second = Alpine::Run.new(directory)
      first.id.should_not eq(second.id)
      Dir.exists?(first.directory).should be_true
      Dir.exists?(second.directory).should be_true
      File.exists?(first.agent_log_path).should be_true
      File.exists?(second.agent_log_path).should be_true

      latest = File.readlink(File.join(directory, "latest"))
      latest.should eq(File.join("runs", second.id))
      metadata = JSON.parse(File.read(second.metadata_path)).as_h
      metadata["run_id"].as_s.should eq(second.id)
      metadata["status"].as_s.should eq("running")
      metadata["bootstrap_status"].as_s.should eq("pending")
      metadata["host_pid"].as_i.should eq(Process.pid)
    end
  end
end
