HELP_MESSAGE = <<-S
alpine.agent boots an Alpine ISO or an installed virtual disk.

Usage:
  alpine.agent boot
  alpine.agent cmdd [PATH_TO_YAML_FILE]
  alpine.agent mkiso [CONFIG.yml|OUTPUT.iso]
  alpine.agent --help
  alpine.agent --version

boot performs the basic guest bootstrap and starts the host Tmux REPL.
cmdd performs the same bootstrap, installs cmdd, and starts the REPL.
mkiso builds an ISO in the guest and copies it to the host.
With no path, mkiso uses the default QEMU Guest Agent configuration.
A YAML path selects a host config; any other path selects the output.

mkiso keeps the current host REPL focus. Detailed output is streamed
to the detached mkiso-build window in the alpine tmux session.

If an Alpine ISO exists in ~/Downloads/ISOs, boot it first.
Otherwise, attach regular files from ./disks/ and boot from disk.
The agent runs until the REPL session closes or Ctrl-C is pressed.

YAML command file:
  A non-empty YAML sequence of shell-command strings, for example:
    - apk update
    - apk add curl
    - curl -I https://example.com

REPL:
  iso validate CONFIG.yml
    Transfer and validate the ISO configuration inside the Alpine guest.
  iso build CONFIG.yml
    Build an ISO in the Alpine guest; follow output
    in the iso-build window.
  ALPINE_AGENT_REPL_FOCUS=true|false (default: true)
    true  Switch the current Tmux client to the REPL.
    false Keep the client in the boot pane; switch with:
          tmux switch-client -t alpine

Logging:
  XEPHYR_LOG_LEVEL=INFO|DEBUG|TRACE (default: INFO)
S

def print_help
  puts HELP_MESSAGE
end
