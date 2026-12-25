private def validate! : Nil
  raise ArgumentError.new("invalid binary name") unless
    name.matches?(/\A[a-z0-9][a-z0-9.-]*\z/)
  unless package_name.matches?(/\A[a-z0-9][a-z0-9-]*\z/)
    raise ArgumentError.new("invalid APK package name")
  end
  valid_repo = /\Ahttps:\/\/[A-Za-z0-9._\/:+-]+\z/
  raise ArgumentError.new("invalid source repository") unless
    repository.matches?(valid_repo)
  valid_sha = /\A[0-9a-f]{40}\z/
  raise ArgumentError.new("invalid source revision") unless
    revision.matches?(valid_sha)
  valid_branch = /\A[A-Za-z0-9][A-Za-z0-9._\/-]*\z/.matches?(branch)
  valid_branch &&= !branch.includes?("..")
  raise ArgumentError.new("invalid source branch") unless valid_branch
  if path = source_path
    expected = "/mnt/shared/alpine/bin/sources/#{name}/#{revision}"
    raise ArgumentError.new("invalid staged source path") unless
      path == expected
  end
  valid_target = /\Asrc\/[A-Za-z0-9._\/-]+\.(cr|rs)\z/
  unless valid_target.matches?(target) && !target.includes?("..")
    raise ArgumentError.new("invalid source target")
  end
  valid_install = ["/usr/bin/", "/usr/local/bin/"].any? do |prefix|
    install_path.starts_with?(prefix)
  end
  raise ArgumentError.new("invalid installation path") unless
    valid_install && File.basename(install_path) == name
  packages.each do |package|
    valid = package.matches?(/\A[a-z0-9][a-z0-9-]*\z/)
    raise ArgumentError.new("invalid APK package") unless valid
  end
end
