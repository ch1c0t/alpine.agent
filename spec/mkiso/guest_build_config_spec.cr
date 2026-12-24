require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::MKISOConfig do
  it "creates a default guest build config in shared storage" do
    SpecSupport.with_state_directory do |directory|
      shared = File.join(directory, "shared")
      run = Alpine::Run.new(directory)
      config = Alpine::MKISOConfig.guest_build_path(run, shared)
      settings = Alpine::MKISOConfig.read(config)
      settings.output_dir.should eq("/mnt/shared/alpine/iso/output")
      settings.filename.should match(/\Aalpine-.*\.iso\z/)
      output = File.join(shared, "alpine", "iso", "output")
      File.directory?(output).should be_true
      File.read(config).should contain("profile: virt")
      File.read(config).should contain("qemu-guest-agent")
    end
  end
end
