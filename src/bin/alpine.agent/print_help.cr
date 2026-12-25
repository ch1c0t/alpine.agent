HELP_MESSAGE = <<-S
alpine.agent boots an Alpine guest and opens its host REPL.

Usage:
  alpine.agent boot
  alpine.agent cmdd [PATH_TO_YAML_FILE]
  alpine.agent mkiso [PATH]
  alpine.agent --help | --version

boot starts an Alpine guest and its guest-connected REPL.
cmdd also installs cmdd; an optional YAML file supplies commands.
mkiso builds an ISO in the guest and copies it to the host.

Guest REPL:
  binary list                 List configured guest binaries.
  binary update NAME [PATH]   Stage, build, and install a binary.
  iso update [SOURCE_PATH]    Alias for binary update alpine.iso.
  cmdd update [SOURCE_PATH]   Alias for binary update cmdd.
  runtime-probe install       Build and install the static Rust probe.
  iso validate CONFIG.yml     Validate inside the guest.
  iso build [CONFIG.yml]      Build; defaults to the QGA Virt config.

Runtime probe logs are saved under shared/alpine/runtime-probe/<run-id>/.

Set ALPINE_AGENT_REPL_FOCUS=false to keep the current Tmux client
in its current pane. Switch to the REPL with:
  tmux switch-client -t alpine
S

def print_help
  puts HELP_MESSAGE
end
