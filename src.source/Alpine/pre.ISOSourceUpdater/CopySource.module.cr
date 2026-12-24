
private def copy_source_files(destination : String) : Nil
  source_files.each do |source|
    relative = source.sub("#{@checkout_path}/", "")
    target = File.join(destination, relative)
    Dir.mkdir_p(File.dirname(target))
    File.copy(source, target)
  end
end

private def remove_entry(path : String) : Nil
  if File.symlink?(path) || File.file?(path)
    File.delete(path)
  elsif Dir.exists?(path)
    Dir.children(path).each do |entry|
      remove_entry(File.join(path, entry))
    end
    Dir.delete(path)
  end
end
