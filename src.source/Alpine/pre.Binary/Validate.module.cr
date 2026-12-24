private def validate! : Nil
  raise ArgumentError.new("invalid binary name") unless
    name.matches?(/\A[a-z0-9][a-z0-9.-]*\z/)
  valid_repo = /\Ahttps:\/\/[A-Za-z0-9._\/:+-]+\z/
  raise ArgumentError.new("invalid source repository") unless
    repository.matches?(valid_repo)
  valid_sha = /\A[0-9a-f]{40}\z/
  raise ArgumentError.new("invalid source revision") unless
    revision.matches?(valid_sha)
  if path = source_path
    prefix = "/mnt/shared/alpine.iso/sources/"
    valid = path.starts_with?(prefix) &&
      path.size == prefix.size + 40 &&
      path[prefix.size..].matches?(/\A[0-9a-f]{40}\z/)
    raise ArgumentError.new("invalid staged source path") unless valid
  end
  valid_target = /\Asrc\/[A-Za-z0-9._\/-]+\.cr\z/
  raise ArgumentError.new("invalid Crystal target") unless
    target.matches?(valid_target) && !target.includes?("..")
  valid_path = install_path.starts_with?("/usr/local/bin/")
  raise ArgumentError.new("invalid installation path") unless
    valid_path && File.basename(install_path) == name
  packages.each do |package|
    valid = package.matches?(/\A[a-z0-9][a-z0-9-]*\z/)
    raise ArgumentError.new("invalid APK package") unless valid
  end
end
