require "spec"
require "../../src/alpine"

describe Alpine::BinaryCatalog do
  it "lists and resolves all source-built packages" do
    names = ["alpine.iso", "alpine-runtime-probe", "cmdd"]
    Alpine::BinaryCatalog.all.map(&.name).should eq(names)
    Alpine::BinaryCatalog.fetch("cmdd").should eq(Alpine::CMDD::BINARY)
    probe = Alpine::BinaryCatalog.fetch("alpine-runtime-probe")
    probe.branch.should eq("main")
    Alpine::BinaryCatalog.fetch("runtime-probe").should eq(probe)
    Alpine::BinaryCatalog.fetch("alpine.iso")
      .package_name.should eq("alpine-iso")
    expect_raises(ArgumentError) do
      Alpine::BinaryCatalog.fetch("unknown")
    end
  end
end
