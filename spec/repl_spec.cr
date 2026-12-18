require "spec"
require "../src/alpine"

describe Alpine::REPL do
  describe ".font_path" do
    it "maps every supported height to its normal Terminus console font" do
      [12, 14, 16, 18, 20, 22, 24, 28, 32].each do |height|
        Alpine::REPL.font_path(height).should eq("/usr/share/consolefonts/ter-1#{height}n.psf.gz")
      end
    end

    it "rejects unsupported heights" do
      [0, 13, 26, 40].each do |height|
        expect_raises(ArgumentError) do
          Alpine::REPL.font_path(height)
        end
      end
    end
  end
end
