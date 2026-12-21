require "spec"
require "../../src/alpine"

describe Alpine::PackageCache do
  it "extracts release and architecture from virt ISO names" do
    path = "/home/user/Downloads/ISOs/"
    path += "alpine-virt-3.25.1-x86_64.iso"
    result = Alpine::PackageCache.iso_coordinates(path)
    result.should eq({"3.25.1", "x86_64"})
  end

  it "recognizes the extended ISO naming convention" do
    result = Alpine::PackageCache.iso_coordinates(
      "alpine-extended-3.24.2-x86_64.iso"
    )
    result.should eq({"3.24.2", "x86_64"})
  end

  it "returns nil for unsupported image names" do
    result = Alpine::PackageCache.iso_coordinates("custom-alpine.iso")
    result.should be_nil
  end
end
