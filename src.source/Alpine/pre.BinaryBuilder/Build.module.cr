private def build : String
  commands = [
    "echo 'Building Agent-signed APK for #{@binary.name}'",
    "echo 'Installing build dependencies'",
    apk_add_command(compiler_packages),
    "install -d -m 777 '/mnt/shared/alpine/shards-cache'",
    "if ! id agent-build >/dev/null 2>&1; then " +
      "adduser -D -H -s /bin/sh agent-build; fi",
    "work='#{@work}'",
    "rm -rf '#{@package_root}'",
    "install -d -m 700 '#{@package_root}'",
    "mkdir -p \"$work/home\" \"$work/bin\"",
    "trap 'rm -rf \"$work\"' EXIT",
    source_checkout,
    "chown -R agent-build:agent-build '#{@work}'",
    build_script,
    verify_static,
    stage_package,
  ]
  commands.join("\n")
end
