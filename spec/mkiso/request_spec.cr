require "spec"
require "../../src/alpine"

describe Alpine::MKISORequest do
  it "retains the validated host config and destination paths" do
    request = Alpine::MKISORequest.new("/tmp/iso.yml", "/tmp/out.iso")
    request.config_path.should eq("/tmp/iso.yml")
    request.destination.should eq("/tmp/out.iso")
  end
end
