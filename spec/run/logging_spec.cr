require "spec"
require "../../src/logger"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::Run do
  it "persists formatted application logs in the run directory" do
    SpecSupport.with_state_directory do |directory|
      run = Alpine::Run.new(directory)
      Logger.attach_file(run.agent_log_path)
      begin
        Log.info { "persistent agent log entry" }
      ensure
        Logger.detach_file
      end
      File.read(run.agent_log_path).should contain(
        "persistent agent log entry"
      )
    end
  end
end
