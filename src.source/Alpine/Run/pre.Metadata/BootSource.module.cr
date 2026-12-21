def set_boot_source(iso_path : String?, disk_paths : Array(String)) : Nil
  @iso_path = iso_path
  @disk_paths = disk_paths.dup
end
