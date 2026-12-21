def font_path(height : Int32) : String
  unless FONT_HEIGHTS.includes?(height)
    available = FONT_HEIGHTS.map(&.to_s).join(", ")
    message = "Unsupported font height #{height}px. "
    message += "Available heights: #{available}."
    raise ArgumentError.new(message)
  end
  "/usr/share/consolefonts/ter-1#{height}n.psf.gz"
end
