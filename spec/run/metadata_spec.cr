require "spec"
require "json"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::Run do
  it "records the boot source and completion status" do
    SpecSupport.with_state_directory do |directory|
      run = Alpine::Run.new(directory)
      run.set_boot_source(
        "/images/alpine-virt-3.25.1-x86_64.iso", [] of String
      )
      run.bootstrap_started
      run.bootstrap_succeeded
      run.finish

      metadata = JSON.parse(File.read(run.metadata_path)).as_h
      metadata["iso_path"].as_s.should eq(
        "/images/alpine-virt-3.25.1-x86_64.iso"
      )
      metadata["disk_paths"].as_a.should be_empty
      metadata["status"].as_s.should eq("completed")
      metadata["bootstrap_status"].as_s.should eq("succeeded")
      metadata["finished_at"].as_s.should_not be_empty
    end
  end
end
