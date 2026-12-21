require "spec"
require "../../src/alpine"

describe Alpine::GuestConsole do
  it "maps supported heights to Terminus console fonts" do
    [12, 14, 16, 18, 20, 22, 24, 28, 32].each do |height|
      path = Alpine::GuestConsole.font_path(height)
      path.should eq("/usr/share/consolefonts/ter-1#{height}n.psf.gz")
    end
  end

  it "rejects unsupported font heights" do
    [0, 13, 26, 40].each do |height|
      expect_raises(ArgumentError) do
        Alpine::GuestConsole.font_path(height)
      end
    end
  end
end
