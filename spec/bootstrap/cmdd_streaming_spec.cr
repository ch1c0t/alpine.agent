require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::CMDDProvisioner do
  it "writes complete lines with one stream prefix" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      cache = Alpine::PackageCache.new(shared, "3.25.1", "x86_64")
      apk = File.join(cache.host_directory, "cmdd-x86_64.apk")
      File.write(apk, "apk")
      File.write(File.join(cache.host_directory, "cmdd.rsa.pub"), "key")
      events = [] of String
      run = Alpine::Run.new(directory)
      agent = SpecSupport::GuestAgent.new(events)
      provisioner = Alpine::Agent::CMDDProvisioner.new(
        agent, run, cache, shared
      )
      provisioner.install
      output = File.read(run.cmdd_build_log_path)
      expected = "[stdout] cmdd build output\n"
      expected += "[stderr] cmdd build diagnostics\n"
      expected += "[stdout] partial\n"
      output.should eq(expected)
      events_log = File.read(run.bootstrap_log_path)
      events_log.should_not contain("build output")
    end
  end
end
