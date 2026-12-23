def fingerprint : String
  definition = [
    "format=1",
    name,
    repository,
    revision,
    target,
    install_path,
    "shards=#{shards}",
    "packages=#{packages.join(",")}",
    "flags=--release --static --no-debug",
  ].join("\n")
  Digest::SHA256.hexdigest(definition)
end
