private def copy_iso(source, destination)
  raise "Guest did not stage an ISO at #{source}" unless
    File.file?(source) && File.size(source) > 0
  Dir.mkdir_p(File.dirname(destination))
  temporary = "#{destination}.tmp-#{Process.pid}"
  File.copy(source, temporary)
  File.rename(temporary, destination)
  File.delete(source)
ensure
  File.delete(temporary) if temporary && File.file?(temporary)
end
