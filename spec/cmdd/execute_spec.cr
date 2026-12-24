require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::CMDDProvisioner do
  it "copies a YAML plan into shared storage before running cmdd" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      Dir.mkdir_p(shared)
      source = File.join(directory, "commands.yml")
      content = "- apk update\n- apk add curl\n"
      File.write(source, content)
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::CMDDProvisioner.new(
        agent, run, nil, shared
      )
      provisioner.install
      provisioner.run(source)
      relative = File.join("alpine", "cmdd", run.id, "commands.yml")
      File.read(File.join(shared, relative)).should eq(content)
      reports = File.join("alpine", "cmdd", run.id, "runs")
      expected = "qga.execute_streaming:CMDD_RUNS_DIR='/mnt/shared/"
      expected += "#{reports}' cmdd '/mnt/shared/#{relative}'"
      events.last.should eq(expected)
    end
  end
end
