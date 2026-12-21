def default_iso_path(home : String = ENV.fetch("HOME")) : String
  File.expand_path(
    File.join(home, "Downloads", "ISOs", DEFAULT_ISO_FILENAME)
  )
end

def iso_path(
  override : String? = ENV[ISO_ENV]?,
  home : String = ENV.fetch("HOME")
) : String?
  if configured_path = override
    configured_path = configured_path.strip
    if configured_path.empty?
      raise ArgumentError.new("#{ISO_ENV} is set but empty")
    end

    path = File.expand_path(configured_path)
    valid = File.file?(path) && File.size(path) > 0
    unless valid
      raise ArgumentError.new(
        "#{ISO_ENV} must point to an existing, non-empty ISO: #{path}"
      )
    end
    path
  else
    path = default_iso_path(home)
    File.file?(path) && File.size(path) > 0 ? path : nil
  end
end
