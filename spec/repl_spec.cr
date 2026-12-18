require "spec"
require "../src/alpine"

describe Alpine::REPL do
  describe ".font_path" do
    it "maps every supported height to an installed normal Terminus font" do
      Alpine::REPL::FONT_HEIGHTS.each do |height|
        Alpine::REPL.font_path(height).should eq("/usr/share/consolefonts/ter-1#{height}n.psf.gz")
      end
    end

    it "rejects unsupported heights" do
      expect_raises(ArgumentError) do
        Alpine::REPL.font_path(13)
      end
    end
  end
end
