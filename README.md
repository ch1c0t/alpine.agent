# alpine.agent

A Crystal application that boots an Alpine Linux guest in QEMU, configures its
console, and exposes a small interactive REPL.

## Requirements

- Crystal 1.22 or newer
- QEMU and the xephyr.run / xephyr.kill executables provided by
  [xephyr.context](https://github.com/ch1c0t/xephyr.context)
- Tesseract OCR with English language data
- A running LavinMQ instance configured for
  [global-amqp_channel](https://github.com/ch1c0t/crystal.global-amqp_channel)
- tmux
- OpenSSL for the Agent's persistent APK signing key

The QEMU implementation is provided by
[ch1c0t/crystal.qemu](https://github.com/ch1c0t/crystal.qemu).

## Build

~~~sh
bundle install
shards install
bundle exec rake
~~~

## Run

Start the Alpine guest and its guest-connected host REPL:


~~~sh
./bin/alpine.agent boot

# Install cmdd after bootstrap, optionally running a YAML command list.
./bin/alpine.agent cmdd [PATH_TO_YAML_FILE]
~~~

By default, the agent checks
~/Downloads/ISOs/alpine-virt-3.25.1-x86_64.iso. Override that choice with
the ALPINE_AGENT_ISO environment variable, using an absolute path or a path
relative to the current working directory:

~~~sh
ALPINE_AGENT_ISO="$HOME/Downloads/ISOs/alpine-virt-3.24.2-x86_64.iso" \
  ./bin/alpine.agent boot
~~~

An explicitly configured path must refer to an existing, non-empty file;
otherwise startup fails with an error instead of silently booting a disk.
When ALPINE_AGENT_ISO is unset and the default ISO is absent, the agent falls
back to regular, non-empty files under ./disks/ and QEMU attaches those disk
files. The APK cache is selected from the chosen ISO filename when it identifies
an Alpine release and architecture.

## Per-run state

Each invocation creates a private, persistent directory under
`$XDG_STATE_HOME/alpine.agent/runs/` when XDG_STATE_HOME is absolute, or
`~/.local/state/alpine.agent/runs/` otherwise. A run directory contains:

- `run.json` — run ID, host PID, timestamps, selected ISO or disk files, and
  separate host-run and guest-bootstrap statuses.
- `bootstrap.jsonl` — machine-readable bootstrap events and per-command
  outcomes.
- `guest-console/ocr.log` — OCR text captured after guest-console commands
  return to the root prompt.
- `cmdd-build.log` — streamed guest stdout and stderr while preparing
  the Agent-signed `cmdd` APK in `cmdd` mode.

The `latest` symlink points to the most recently created run directory.
Previous run directories are retained for diagnosis; they are not deleted
automatically. The APK package cache remains in the QEMU shared directory and
is shared across runs, rather than being copied into per-run state.

After root login, the host alpine REPL starts immediately. Basic guest
provisioning runs in the background, so DNS, mirror discovery, or package
installation failures do not prevent entering or using the host REPL. The
`cmdd` command continues with static `cmdd` installation after basic
provisioning. During that step, a detached `cmdd-build` window in the
`alpine` tmux session follows the current run's log without changing the
active REPL window. Retries reuse that window.

## Guest bootstrap

Bootstrap has two stages, separated by one explicit handoff:

1. **Guest console:** before QEMU Guest Agent is available, the host configures
   networking and package repositories, mounts the shared 9p directory, then
   installs, enables, and starts QEMU Guest Agent. When an APK cache is
   configured, the guest verifies that it is visible before installing QGA.
2. **QEMU Guest Agent:** the host waits for the agent, verifies that commands
   execute successfully, prepares the shared 9p directory, and ensures the
   24px Terminus font. Custom ISOs skip runtime font setup when OpenRC's
   `consolefont` service and the matching boot configuration are present.
   Stock ISOs install the font packages if needed and run `setfont`.

The guest console is only the bootstrap transport. Once QEMU Guest Agent is
available, provisioning no longer simulates keyboard input.
This boundary keeps the bootstrap easy to reason about: console commands exist
only to bring up QGA; every later guest operation uses the same structured
command API.

## Agent-built guest APKs

The runtime probe, `cmdd`, and `alpine.iso` are always installed from
Agent-built APKs. On a cache miss, the host refreshes the configured
upstream `main` branch and stages an immutable source snapshot. The
guest compiles each executable as an unprivileged build user, verifies
static linkage, and stages the resulting file for APK packaging.

The private RSA key is kept under the host's
`$XDG_STATE_HOME/alpine.agent/keys/` directory (or
`~/.local/state/alpine.agent/keys/` when XDG_STATE_HOME is unset).
It is never stored in the shared 9p directory and is not available to
the source build process. The host transfers it through QEMU Guest
Agent file I/O only after compilation has completed. The guest then
creates the APK with `apk mkpkg --sign-key`, verifies it against an
Agent-only keyring, and removes temporary key material after signing.

The three tools are not loaded from GitHub Releases, from the legacy
shared APK cache, or from arbitrary APK/key pairs. Agent-built packages
are cached under `shared/alpine/apk-cache/agent/`, partitioned by
package name, source fingerprint, build definition, signing-key
fingerprint, version, and guest architecture. Compiler and other
Alpine repository packages continue using the normal signed Alpine
repositories and the existing shared APK archive cache.

See [docs/AGENT_SIGNED_APKS.md](docs/AGENT_SIGNED_APKS.md) for the
signing boundary, cache layout, and key rotation procedure.

## Install and run cmdd

`alpine.agent boot` performs only the basic bootstrap described above. Use
`alpine.agent cmdd` to perform that same boot and bootstrap, then build
and install the Agent-signed `cmdd` APK from `ch1c0t/cmdd:main`.
The guest caches the signed package by source, build definition,
Agent key, version, and architecture. The normal Alpine APK cache is
reused for compiler packages.

Pass a YAML file to execute its command list after installation:

~~~sh
./bin/alpine.agent cmdd ./commands.yml
~~~

The file must contain a non-empty YAML sequence of shell-command strings:

~~~yaml
- apk update
- apk add curl
- curl -I https://example.com
~~~

The host copies the file into the VM's shared 9p directory and runs
`cmdd` against that guest-side copy. Commands run sequentially in the guest.
The host REPL remains available while provisioning and command execution run.

Install the managed guest tools from the host REPL with the universal
package commands:

~~~text
add runtime-probe
add cmdd
add alpine.iso
~~~

Each command refreshes the configured upstream `main` branch on the host,
stages an immutable source snapshot, and checks the Agent-signed APK cache.
On a valid cache hit, the cached APK is installed without compiling. On a
cache miss, the guest builds a static executable as the unprivileged
`agent-build` user, verifies static linkage, packages and signs the APK
with the Agent key, verifies the signature, caches it, and installs it.
Release APKs and APK/key pairs in the legacy shared cache are never trusted.

Use `update NAME` to refresh the source and update the installed package.
The source fingerprint and build definition determine the APK cache key, so
an unchanged source can still reuse its verified signed APK.

~~~text
update runtime-probe
update cmdd
update alpine.iso
~~~

The runtime probe installs as `alpine-runtime-probe`; `alpine.iso`
installs as the APK package `alpine-iso`. The same signed-APK pipeline
is used by the `cmdd` bootstrap command and by `iso build`/`iso validate`.
Package logs are retained at
`shared/alpine/packages/<package>/<agent-run-id>/install.log`,
including on failure.

`binary list` lists the managed package definitions. The old
`binary update`, `cmdd update`, `iso update`, and
`runtime-probe install` command forms are replaced by `add` and
`update`.

For an ISO whose filename identifies its Alpine release and architecture,
the normal repository package archive cache lives in the QEMU shared
directory under:

~~~text
alpine/apk-cache/v3.25/x86_64/
~~~

The path is partitioned by Alpine minor release and architecture. It is
therefore safe to retain repository package archives for more than one
Alpine release or guest architecture in the same host shared directory.
The default ISO uses Alpine 3.25 on x86_64; other recognized ISO names get
their own cache directory. Disk boots and ISO names that do not identify a
release and architecture continue to install repository packages without
the persistent cache.

The Agent-built tool APK cache is separate from this repository package
archive cache. Files placed in the legacy release-asset layout are ignored
for the three managed tools.

APK receives `--cache-dir` and `--cache-predownload` for QEMU Guest Agent,
its dependencies, and the Terminus packages when a stock ISO needs them.
The first boot downloads missing archives into the host cache. On later boots, APK can reuse a cached
archive when it matches the package selected from the configured repository
indexes; if the repository publishes a different package version or digest,
APK downloads and caches that package instead. Normal repository and package
signature verification remain enabled. Repository indexes may still need to
be refreshed over the network.

The console input is intentionally kept free of shell operators. Every
character is sent with QMP `send-key` using an explicit QEMU keycode; no
host-side `xdotool` text injection is mixed into the command. Each QMP call
presses only one character (or a simultaneous modifier chord), holds it for
50 ms, and waits 75 ms before sending the next one. This pacing gives the guest
keyboard driver time to observe each press and release. Spaces, lowercase
letters, digits, path punctuation, and hyphens are mapped explicitly.
Underscores are emitted as a Shift+Minus key chord. Bootstrap checks
command output for common errors and verifies that the host-created cache
directory is visible inside the guest through the 9p mount before asking APK
to use the cache. This functional check avoids relying on exact OCR
transcription of `/proc/mounts` paths.

The default Virt ISO boots diskless. Package installations and runlevel changes
made in that live guest are not persisted across reboots, but the custom ISO's
baked-in packages and apkovl configuration are applied on each boot. QEMU
Guest Agent is still installed on each boot, while its package archive and
dependencies can be reused.

## Build an ISO and copy it to the host

Run the synchronous host command:

~~~sh
./bin/alpine.agent mkiso
./bin/alpine.agent mkiso ./custom-qga.yml
./bin/alpine.agent mkiso "$HOME/Downloads/custom.iso"
~~~

With no argument, mkiso uses the bundled Alpine Virt configuration
that installs QEMU Guest Agent, `font-terminus`, and `kbd`, and enables
`consolefont` at boot. When `iso.filename` is omitted, mkiso generates a
unique UTC-timestamped name such as
`alpine-20261224T001000Z-12345.iso`. The run identifier suffix prevents
collisions between builds started in the same second. An explicitly
configured filename remains unchanged. Any other path selects the
destination ISO filename; an existing directory or a path ending in /
receives the configured or generated filename.

mkiso starts the guest-connected host REPL before provisioning or building begins.
When launched outside tmux, it attaches to that REPL. From an existing
tmux client, it leaves the invoking pane focused; switch with
`tmux switch-client -t alpine`. Concise stage updates appear there,
while detailed stdout, stderr, and agent events stream into the detached mkiso-build
window in the alpine tmux session. The guest build log is retained in the
shared run directory at `alpine/mkiso/<run-id>/build.log`; on failure, its
last 80 lines are included in the window output.

The default configuration is also available as
examples/alpine-virt-qga.yml.

## Build Alpine ISOs in the guest

The REPL exposes guest-side Alpine ISO building:

- `iso validate CONFIG.yml` — transfer and validate a configuration inside
  the running Alpine guest.
- `iso build [CONFIG.yml]` — build an ISO natively inside the guest, streaming
  output to the detached `iso-build` tmux window. Without a path, it uses the
  bundled QEMU Guest Agent Virt config and saves the ISO under the host's
  shared directory at `shared/alpine/iso/output/`.

The custom ISO includes `font-terminus` and `kbd`, sets
`/etc/conf.d/consolefont` to `ter-124n.psf.gz`, and enables OpenRC's
`consolefont` service in the `boot` runlevel. This applies the 24px
Terminus font during boot, before the login prompt. The bootloader and early
kernel messages may still use their own earlier font.

For stock ISOs such as `alpine-virt-3.25.1-x86_64.iso`, the agent checks
for that boot-time configuration after QEMU Guest Agent connects. If absent,
it refreshes APK indexes when either package is missing, installs
`font-terminus` and `kbd`, and runs `setfont` for the current boot.

The guest-connected REPL started by `alpine.agent boot` controls
binaries installed in the running Alpine guest. Use the unified updater:

~~~text
binary list
binary update alpine.iso
binary update cmdd
~~~

Project aliases remain available:

~~~text
iso update
iso update /path/to/alpine.iso
cmdd update
cmdd update /path/to/cmdd
~~~

The updater refreshes each project's configured Git branch on the host, or
snapshots a supplied local Git working tree including uncommitted changes.
It stages an immutable, content-fingerprinted source snapshot in the QEMU
shared directory, then builds a static executable as an unprivileged guest
user, packages it with apk-tools, signs it with the Agent key after the build,
verifies it, caches the signed APK, and installs it in the running guest.
No guest reboot is required. Updating a binary does not build an ISO image
or execute a cmdd YAML workload.

Source snapshots live under
`shared/alpine/bin/sources/<binary>/<fingerprint>`. Agent-signed
packages are cached under
`shared/alpine/apk-cache/agent/<package>/<source>/<definition>/<key>/`,
with version and architecture subdirectories. Each entry has a manifest
and SHA-256 checksum; cache hits also require APK signature verification.

Adding another project requires a `Binary` definition and a catalog entry.
Project-specific build requirements remain in that definition; the common
source updater and guest builder handle the shared lifecycle. The host needs
Git and OpenSSL, but not Crystal or the guest's static-linking toolchain.

The ISO itself is still built inside the Alpine guest with Alpine's native
`mkimage.sh`; Docker is not used. Native ISO build prerequisites are
installed in the guest through APK, using the existing shared APK cache.

The guest's root filesystem is diskless, so configure the ISO output and
builder state under the shared mount to retain them after the VM stops. For
example:

~~~yaml
iso:
  output_dir: /mnt/shared/alpine/iso/output

state_dir: /mnt/shared/alpine/iso/runs
~~~

See [ch1c0t/alpine.iso](https://github.com/ch1c0t/alpine.iso) for the
configuration schema and additional options.

The REPL provides:

- `ocr` — recognize text in the latest captured guest display frame.
- `bootstrap` — retry guest provisioning after a failure.
- `font <height>` — temporarily change the guest console font height in
  pixels. Supported heights are 12, 14, 16, 18, 20, 22, 24, 28, 32. For
  example, `font 16` selects ter-116n, and `font 32` selects ter-132n.
  Changes are executed through QEMU Guest Agent; the ISO's 24px default
  is reapplied on the next boot.

If automatic provisioning fails, its error is written to the host log and the
host REPL stays available. Inspect the guest with `ocr` and retry with
`bootstrap`.

Set `ALPINE_AGENT_REPL_FOCUS=false` to leave the current tmux client in the
boot pane. Switch to the REPL with: `tmux switch-client -t alpine`.

Set `XEPHYR_LOG_LEVEL=DEBUG` or `TRACE` for more diagnostics.
