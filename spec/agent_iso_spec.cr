require "spec"
require "../src/alpine"

describe Alpine::Agent do
  describe ".default_iso_path" do
    it "keeps the existing default ISO location" do
      Alpine::Agent.default_iso_path("/home/example").should eq(
        "/home/example/Downloads/ISOs/alpine-virt-3.25.1-x86_64.iso"
      )
    end
  end

  describe ".iso_path" do
    it "uses the explicitly configured non-empty ISO file" do
      File.tempfile("alpine-agent", ".iso") do |file|
        file.print("ISO image")
        file.flush

        Alpine::Agent.iso_path(file.path, "/unused-home").should eq(File.expand_path(file.path))
      end
    end

    it "rejects an empty environment-variable override" do
      expect_raises(ArgumentError) do
        Alpine::Agent.iso_path("  ", "/unused-home")
      end
    end

    it "rejects a missing explicit ISO instead of falling back to disks" do
      missing_iso = File.join(Dir.tempdir, "alpine-agent-missing-#{Process.pid}.iso")

      expect_raises(ArgumentError) do
        Alpine::Agent.iso_path(missing_iso, "/unused-home")
      end
    end

    it "returns nil when neither an override nor the default ISO exists" do
      Alpine::Agent.iso_path(nil, "/path/that/does/not/exist").should be_nil
    end
  end
end
