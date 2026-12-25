def fingerprint : String
  flags = rust? ? "rustc --edition=2021 -C opt-level=1" :
    "crystal --release --static --no-debug"
  definition = [
    "format=3", name, package_name, repository, revision, branch, target,
    install_path, compiler_name, "flags=#{flags}",
    "shards=#{shards}", "packages=#{packages.join(",")}",
    source_path ? "source_path=#{source_path}" : "source_path=remote",
  ].join("\n")
  Digest::SHA256.hexdigest(definition)
end
