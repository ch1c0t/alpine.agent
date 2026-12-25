private def stage_source : Nil
  Dir.mkdir_p(@source_directory)
  copy_tree(File.join(@checkout_path, "src"),
    File.join(@source_directory, "src"))
  script = "build-alpine-runtime-probe.sh"
  File.copy(File.join(@checkout_path, script),
    File.join(@source_directory, script))
end

private def copy_tree(source : String, target : String) : Nil
  Dir.mkdir_p(target)
  Dir.children(source).each do |entry|
    from = File.join(source, entry)
    to = File.join(target, entry)
    if Dir.exists?(from)
      copy_tree(from, to)
    elsif File.file?(from)
      File.copy(from, to)
    end
  end
end
