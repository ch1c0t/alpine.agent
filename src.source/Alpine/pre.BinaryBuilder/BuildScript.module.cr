private def build_script : String
  lines = ["set -eu", "export HOME='#{@work}/home'"]
  lines << "cd '#{@work}'"
  lines << "shards install" if @binary.shards
  lines << compile_command
  header = "cat > '#{@work}/build.sh' <<'AGENT_BUILD_SCRIPT'\n"
  runner = "\nAGENT_BUILD_SCRIPT\n"
  runner += "chmod 644 '#{@work}/build.sh'\n"
  runner += "su -s /bin/sh -c 'sh #{@work}/build.sh' agent-build"
  header + lines.join("\n") + runner
end
