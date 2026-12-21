require "spec"
require "../src/alpine"

describe Alpine::CMDD do
  it "resolves an explicit binary path" do
    File.tempfile("cmdd") do |binary|
      resolved = Alpine::CMDD.source(binary.path)
      resolved.should eq(File.expand_path(binary.path))
    end
  end

  it "rejects a path that is not a file" do
    expect_raises(Exception) do
      Alpine::CMDD.source("/missing/cmdd")
    end
  end
end
