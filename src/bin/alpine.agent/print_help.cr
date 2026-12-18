HELP_MESSAGE = <<-S
alpine.agent boots an Alpine Linux ISO or an installed virtual disk.

Usage:
  alpine.agent boot
  alpine.agent --help
  alpine.agent --version

If ~/Downloads/ISOs/alpine-extended-3.24.2-x86_64.iso exists, boot it first.
Otherwise, attach regular files from ./disks/ and boot from disk. After the
console is configured, starts a Tmux REPL with `ocr` and `font <height>`
commands. The `font` command accepts pixel heights 12, 14, 16, 18, 20, 22,
24, 28, and 32. The agent runs until the REPL session is closed or Ctrl-C is
pressed.

REPL:
  ALPINE_AGENT_REPL_FOCUS=true|false (default: true)
    true  Switch the current Tmux client to the REPL session.
    false Keep the client in the boot pane; switch manually with:
          tmux switch-client -t alpine

Logging:
  XEPHYR_LOG_LEVEL=INFO|DEBUG|TRACE (default: INFO)
S

def print_help
  puts HELP_MESSAGE
end
