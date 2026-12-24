
private def install_builder_command : String
  (staged_source_builder || @binary_builder).command
end

private def staged_source_builder : Alpine::BinaryBuilder?
  revision_file = File.join(@shared_path, "alpine.iso", "revision")
  return nil unless File.file?(revision_file)

  revision = File.read(revision_file).strip
  valid_revision = /\A[0-9a-f]{40}\z/
  raise "Invalid staged alpine.iso source revision" unless
    revision.matches?(valid_revision)

  source = File.join(
    @shared_path, "alpine.iso", "sources", revision
  )
  entrypoint = File.join(source, "src", "bin", "alpine.iso.cr")
  raise "Staged alpine.iso source is incomplete: #{source}" unless
    File.file?(entrypoint)

  binary = Alpine::Binary.new(
    name: BINARY.name,
    repository: BINARY.repository,
    revision: revision,
    target: BINARY.target,
    install_path: BINARY.install_path,
    shards: BINARY.shards,
    packages: BINARY.packages,
    source_path: "/mnt/shared/alpine.iso/sources/#{revision}"
  )
  Alpine::BinaryBuilder.new(binary, @package_cache)
end
