def apk_add_command(packages : Array(String)) : String
  if cache = @package_cache
    cache.apk_add_command(packages)
  else
    "apk add --no-cache #{packages.join(" ")}"
  end
end

private def compiler_packages : Array(String)
  packages = %w(apk-tools binutils git) + @binary.packages
  if @binary.rust?
    packages << "rust"
  else
    packages.concat(%w(crystal gc-static))
    packages << "shards" if @binary.shards
  end
  packages.uniq.sort
end
