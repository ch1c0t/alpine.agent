def write_metadata(metadata : Metadata) : Nil
  File.write(@metadata_path, metadata.to_json + "\n")
end
