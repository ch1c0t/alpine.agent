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
  add NAME                     Build if needed and install an APK.
  update NAME                  Refresh source and update the APK.
  binary list                  List managed guest packages.
  iso validate CONFIG.yml      Validate inside the guest.
  iso build [CONFIG.yml]       Build; defaults to the QGA Virt config.

Managed packages:
  runtime-probe  cmdd  alpine.iso

APK install logs: shared/alpine/packages/<package>/
  <run-id>/install.log

Set ALPINE_AGENT_REPL_FOCUS=false to keep the current Tmux client
in its current pane. Switch to the REPL with:
  tmux switch-client -t alpine
S

def print_help
  puts HELP_MESSAGE
end
