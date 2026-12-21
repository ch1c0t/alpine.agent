HELP_MESSAGE = <<-S
alpine.agent boots an Alpine ISO or an installed virtual disk.

Usage:
  alpine.agent boot
  alpine.agent --help
  alpine.agent --version

If an Alpine ISO exists in ~/Downloads/ISOs, boot it first.
Otherwise, attach regular files from ./disks/ and boot from disk.
After console setup, a Tmux REPL starts with an ocr command.
The agent runs until the REPL session closes or Ctrl-C is pressed.

REPL:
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
