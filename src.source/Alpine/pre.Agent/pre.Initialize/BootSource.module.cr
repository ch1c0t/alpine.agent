private def resolve_boot_source : Tuple(String?, Array(String))
  iso_path = Alpine::Agent.iso_path
  disks = existing_disks
  if iso_path
    Log.info { "Booting Alpine ISO from #{iso_path}" }
  elsif disks.empty?
    message = "Alpine ISO not found at "
    message += Alpine::Agent.default_iso_path
    message += "; no non-empty virtual disks in ./disks. Set "
    message += "#{Alpine::Agent::ISO_ENV} to select another ISO."
    raise message
  else
    Log.info { "Booting Alpine from disk #{disks.first}" }
  end
  {iso_path, iso_path ? [] of String : disks}
end

private def existing_disks : Array(String)
  return [] of String unless Dir.exists?("./disks")
  Dir.glob("./disks/*").select do |path|
    File.file?(path) && File.size(path) > 0
  end.sort
end
