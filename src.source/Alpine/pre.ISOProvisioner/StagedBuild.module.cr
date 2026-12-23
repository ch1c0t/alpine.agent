private def build_to_shared_command(
  guest_config : String,
  guest_iso : String,
  guest_log : String,
  settings : MKISOConfig
) : String
  [
    install_builder_command,
    build_tools_command,
    "set +e",
    "build_output=$(alpine.iso build #{shell_quote(guest_config)} 2>&1)",
    "build_status=$?",
    "printf '%s\\n' \"$build_output\"",
    "build_log=$(printf '%s\\n' \"$build_output\" | " +
      "sed -n 's/^Build log: //p' | tail -n 1)",
    "if [ -n \"$build_log\" ] && [ -f \"$build_log\" ]; then",
    "  cp \"$build_log\" #{shell_quote(guest_log)} || exit $?",
    "  if [ \"$build_status\" -ne 0 ]; then",
    "    echo '--- guest build log (last 80 lines) ---'",
    "    tail -n 80 \"$build_log\"",
    "  fi",
    "fi",
    "if [ \"$build_status\" -eq 0 ]; then",
    settings.guest_copy_command(guest_iso),
    "  build_status=$?",
    "fi",
    "if [ -f #{shell_quote(guest_log)} ]; then",
    "  echo \"Build log saved: #{guest_log}\"",
    "fi",
    "exit \"$build_status\"",
  ].join("\n")
end
