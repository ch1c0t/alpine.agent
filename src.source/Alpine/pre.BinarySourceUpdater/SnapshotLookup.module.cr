def self.latest_snapshot(
  binary : Alpine::Binary,
  shared_path : String
) : String?
  root = File.join(
    File.expand_path(shared_path), "alpine", "bin", "sources",
    binary.name
  )
  return nil unless Dir.exists?(root)
  paths = Dir.children(root).select do |name|
    path = File.join(root, name)
    name.matches?(/\A[0-9a-f]{40}\z/) &&
      File.file?(File.join(path, binary.target))
  end.map { |name| File.join(root, name) }
  paths.max_by { |path| File.info(path).modification_time }
end

def self.available_source(
  binary : Alpine::Binary,
  shared_path : String
) : String?
  latest_snapshot(binary, shared_path) || local_checkout(binary)
end

private def self.local_checkout(binary : Alpine::Binary) : String?
  path = File.join(
    Alpine::Run.state_directory, "sources", binary.name
  )
  return nil unless File.exists?(File.join(path, ".git"))
  File.file?(File.join(path, binary.target)) ? path : nil
end
