def command : String
  [
    "set -eu", cache_variables, cache_check,
    "  echo 'Using cached Agent-signed APK'",
    install_package, "  echo AGENT_APK_CACHE_HIT",
    "  exit 0", "fi", build, "echo AGENT_APK_READY",
  ].join("\n")
end
