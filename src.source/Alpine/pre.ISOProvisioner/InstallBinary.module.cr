private def install_builder_command : String
  staged = "/mnt/shared/alpine.iso/bin/alpine.iso"
  commands = [
    "if [ -s '#{staged}' ]; then",
    "  cp '#{staged}' /usr/local/bin/alpine.iso",
    "  chmod 0755 /usr/local/bin/alpine.iso",
    "  echo 'Using host-updated alpine.iso'",
    "else",
    @binary_builder.command,
    "fi",
  ]
  commands.join("\n")
end
