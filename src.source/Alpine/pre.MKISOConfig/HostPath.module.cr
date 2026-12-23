def host_output_path(destination : String? = nil) : String
  if path = destination
    expanded = expand_host_path(path)
    return File.join(expanded, @filename) if
      path.ends_with?("/") || Dir.exists?(expanded)
    return expanded
  end
  File.expand_path(File.join(expand_host_path(@output_dir), @filename))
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
