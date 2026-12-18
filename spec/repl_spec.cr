require "spec"
require "../src/alpine"

describe Alpine::REPL do
  describe ".font_path" do
    it "maps a supported height to its Terminus console font" do
      Alpine::REPL.font_path(16).should eq("/usr/share/consolefonts/ter-116n.psf.gz")
    end

    it "maps the largest supported height" do
      Alpine::REPL.font_path(32).should eq("/usr/share/consolefonts/ter-132n.psf.gz")
    end

    it "rejects unsupported heights" do
      expect_raises(ArgumentError) do
        Alpine::REPL.font_path(13)
      end
    end
  end
end
