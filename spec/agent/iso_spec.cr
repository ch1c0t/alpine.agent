require "spec"
require "../../src/alpine"

describe Alpine::Agent do
  it "keeps the existing default ISO location" do
    path = Alpine::Agent.default_iso_path("/home/example")
    path.should eq(
      "/home/example/Downloads/ISOs/alpine-virt-3.25.1-x86_64.iso"
    )
  end

  it "uses an explicitly configured ISO file" do
    File.tempfile("alpine-agent", ".iso") do |file|
      file.print("ISO image")
      file.flush
      result = Alpine::Agent.iso_path(file.path, "/unused-home")
      result.should eq(File.expand_path(file.path))
    end
  end

  it "rejects an empty override and a missing ISO" do
    expect_raises(ArgumentError) do
      Alpine::Agent.iso_path("  ", "/unused-home")
    end
    expect_raises(ArgumentError) do
      Alpine::Agent.iso_path("/missing/alpine.iso", "/unused-home")
    end
  end

  it "returns nil when the default ISO is absent" do
    result = Alpine::Agent.iso_path(nil, "/path/that/does/not/exist")
    result.should be_nil
  end
end
