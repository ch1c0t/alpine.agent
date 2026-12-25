private def staged_binary(
  binary : Alpine::Binary,
  revision : String
) : Alpine::Binary
  path = "/mnt/shared/alpine/bin/sources/#{binary.name}/#{revision}"
  Alpine::Binary.new(
    name: binary.name, package_name: binary.package_name,
    repository: binary.repository, revision: revision,
    target: binary.target, install_path: binary.install_path,
    branch: binary.branch, shards: binary.shards,
    packages: binary.packages, source_path: path
  )
end
