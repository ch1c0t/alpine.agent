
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
  revision_file = File.join(File.dirname(@staged_path), "revision")
  marker = "#{revision_file}.tmp-#{Process.pid}"
  File.write(marker, "#{revision}\n")
  File.rename(marker, revision_file)
  message = "Staged source snapshot #{revision} for "
  message += "guest-side compilation.\n"
  yield(message)
end
