require "spec"
require "../../src/alpine"

describe Alpine::MKISOConfig do
  it "uses the configured filename in a new output directory" do
    config = Alpine::MKISOConfig.new("~/Downloads/ISOs", "guest.iso")
    output = config.host_output_path("/tmp/new-iso-directory")
    output.should eq("/tmp/new-iso-directory/guest.iso")
  end
end
