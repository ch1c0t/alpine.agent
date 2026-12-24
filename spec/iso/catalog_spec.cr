require "spec"
require "../../src/alpine"

describe Alpine::BinaryCatalog do
  it "lists and resolves configured binaries" do
    Alpine::BinaryCatalog.all.map(&.name).should eq(
      ["alpine.iso", "cmdd"]
    )
    Alpine::BinaryCatalog.fetch("cmdd").should eq(Alpine::CMDD::BINARY)
    expect_raises(ArgumentError) do
      Alpine::BinaryCatalog.fetch("unknown")
    end
  end
end
