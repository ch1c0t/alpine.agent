def host_output_path(
  destination : String? = nil,
  shared_path : String? = nil
) : String
  if path = destination
    expanded = expand_host_path(path)
    is_directory = path.ends_with?("/") || Dir.exists?(expanded)
    is_directory ||= File.extname(expanded).downcase != ".iso"
    return File.join(expanded, @filename) if is_directory
    return expanded
  end
  directory = expand_host_path(@output_dir)
  directory = map_shared_path(directory, shared_path)
  File.join(directory, @filename)
end

private def map_shared_path(path, shared_path)
  return path unless shared = shared_path
  return shared if path == "/mnt/shared"
  prefix = "/mnt/shared/"
  return path unless path.starts_with?(prefix)
  File.join(shared, path[prefix.size..])
end

private def expand_host_path(path : String) : String
  home = ENV.fetch("HOME", Dir.current)
  value = if path == "~"
    home
  elsif path.starts_with?("~/")
    File.join(home, path[2..])
  else
    path
  end
  File.expand_path(value)
end
