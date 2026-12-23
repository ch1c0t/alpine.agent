def read(path : String) : MKISOConfig
  root = YAML.parse(File.read(path)).as_h
  iso = root["iso"]?.try(&.as_h)
  output = iso.try { |v| v["output_dir"]?.try(&.as_s) }
  filename = iso.try { |v| v["filename"]?.try(&.as_s) }
  new(output || DEFAULT_OUTPUT_DIR, filename || DEFAULT_FILENAME)
end
