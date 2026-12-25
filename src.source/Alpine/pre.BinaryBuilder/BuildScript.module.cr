private def build_script : String
  lines = [
    "set -eu",
    "export HOME='#{@work}/home'",
    "export SHARDS_CACHE_PATH='/mnt/shared/alpine/shards-cache'",
  ]
  lines << "cd '#{@work}'"
  if @binary.shards
    lines << "if shards install --local; then :; else shards install; fi"
  end
  lines << compile_command
  header = "cat > '#{@work}/build.sh' <<'AGENT_BUILD_SCRIPT'\n"
  runner = "\nAGENT_BUILD_SCRIPT\n"
  runner += "chmod 644 '#{@work}/build.sh'\n"
  runner += "su -s /bin/sh -c 'sh #{@work}/build.sh' agent-build"
  header + lines.join("\n") + runner
end
