def resolve_filename(
  source : String, destination : String,
  run_id : String, now : Time = Time.utc
) : String
  document = YAML::Nodes.parse(File.read(source))
  root = document.nodes.first.as(YAML::Nodes::Mapping)
  iso = find_mapping(root, "iso")
  return source if iso && mapping_has_key?(iso, "filename")
  unless iso
    iso = YAML::Nodes::Mapping.new
    root[YAML::Nodes::Scalar.new("iso")] = iso
  end
  iso << YAML::Nodes::Scalar.new("filename")
  iso << YAML::Nodes::Scalar.new(timestamped_filename(run_id, now))
  yaml = YAML.build { |builder| document.to_yaml(builder) }
  File.write(destination, yaml)
  destination
end

private def find_mapping(
  root : YAML::Nodes::Mapping, name : String
) : YAML::Nodes::Mapping?
  root.each do |key, value|
    return value.as(YAML::Nodes::Mapping) if
      key.as(YAML::Nodes::Scalar).value == name
  end
  nil
end

private def mapping_has_key?(mapping, name : String) : Bool
  mapping.each do |key, _|
    return true if key.as(YAML::Nodes::Scalar).value == name
  end
  false
end
