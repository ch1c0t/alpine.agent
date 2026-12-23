def apk_add_command(packages : Array(String)) : String
  if cache = @package_cache
    cache.apk_add_command(packages)
  else
    "apk add --no-cache #{packages.join(" ")}"
  end
end

private def compiler_packages : Array(String)
  packages = COMMON_PACKAGES + @binary.packages
  packages << "shards" if @binary.shards
  packages.uniq.sort
end
