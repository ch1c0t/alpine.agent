private def build : String
  commands = [
    "  echo 'Cache miss; building static #{@binary.name}'",
    "  #{apk_add_command(compiler_packages)}",
    "  work=\"$(mktemp -d '/tmp/alpine-binary.XXXXXX')\"",
    "  trap 'rm -rf \"$work\"' EXIT",
    "  git init \"$work\" >/dev/null 2>&1",
    "  git -C \"$work\" fetch --depth 1 " +
      "'#{@binary.repository}' '#{@binary.revision}'",
    "  git -C \"$work\" checkout --detach FETCH_HEAD",
    "  cd \"$work\"",
  ]
  commands << "  shards install" if @binary.shards
  commands.concat(compile_commands)
  commands.concat(store_commands)
  commands.join("\n")
end
