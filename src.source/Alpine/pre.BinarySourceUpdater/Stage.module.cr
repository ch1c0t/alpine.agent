private def stage_source(
  revision : String,
  &on_output : String -> 
) : Nil
  Dir.mkdir_p(@staged_path)
  target = File.join(@staged_path, revision)
  unless Dir.exists?(target)
    temporary = "#{target}.tmp-#{Process.pid}"
    remove_entry(temporary)
    Dir.mkdir_p(temporary)
    copy_source_files(temporary)
    File.rename(temporary, target)
  end
  File.touch(target)
  yield("Staged #{@binary.name} source snapshot #{revision}.\n")
end
