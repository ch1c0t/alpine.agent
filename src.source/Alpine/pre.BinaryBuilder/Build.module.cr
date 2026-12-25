private def build : String
  commands = [
    "echo 'Building Agent-signed APK for #{@binary.name}'",
    "echo 'Installing build dependencies'",
    apk_add_command(compiler_packages),
    "if ! id agent-build >/dev/null 2>&1; then " +
      "adduser -D -H -s /bin/sh agent-build; fi",
    "work='#{@work}'",
    "package_root='#{@package_root}'",
    "mkdir -p \"$work/home\" \"$work/bin\" \"$package_root\"",
    "trap 'rm -rf \"$work\" \"$package_root\"' EXIT",
    source_checkout,
    "chown -R agent-build:agent-build '#{@work}'",
    build_script,
    verify_static,
    package_command,
  ]
  commands.join("\n")
end
