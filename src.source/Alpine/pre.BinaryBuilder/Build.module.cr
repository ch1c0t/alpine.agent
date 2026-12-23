private def build : String
  commands = [
    "  echo 'Cache miss; building static #{@binary.name}'",
    "  echo 'Installing build dependencies'",
    "  #{apk_add_command(compiler_packages)}",
    "  echo 'Preparing source workspace'",
    "  work=\"$(mktemp -d '/tmp/alpine-binary.XXXXXX')\"",
    "  trap 'rm -rf \"$work\"' EXIT",
    "  git init \"$work\" >/dev/null 2>&1",
    "  echo 'Fetching pinned source revision'",
    "  git -C \"$work\" fetch --depth 1 " +
      "'#{@binary.repository}' '#{@binary.revision}'",
    "  git -C \"$work\" checkout --detach FETCH_HEAD",
    "  echo 'Source checkout ready'",
    "  cd \"$work\"",
  ]
  if @binary.shards
    commands << "  echo 'Resolving Shards dependencies'"
    commands << "  shards install"
    commands << "  echo 'Shards dependencies installed'"
  end
  commands << "  echo 'Compiling static #{@binary.name}'"
  commands.concat(compile_commands)
  commands.concat(store_commands)
  commands.join("\n")
end
