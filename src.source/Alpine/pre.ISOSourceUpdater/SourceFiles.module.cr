
private def source_files : Array(String)
  files = [] of String
  collect_source_files(@checkout_path, files)
  files.sort
end

private def collect_source_files(
  directory : String,
  files : Array(String)
) : Nil
  Dir.children(directory).sort.each do |entry|
    next if entry == ".git"
    path = File.join(directory, entry)
    if Dir.exists?(path)
      collect_source_files(path, files)
    elsif File.file?(path)
      files << path
    end
  end
end
