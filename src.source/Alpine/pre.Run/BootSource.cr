def set_boot_source(iso_path : String?, disk_paths : Array(String)) : Nil
  @mutex.synchronize do
    @metadata.set_boot_source(iso_path, disk_paths)
    @store.write_metadata(@metadata)
  end
end
