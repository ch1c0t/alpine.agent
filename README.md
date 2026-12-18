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

The QEMU implementation is provided by
[ch1c0t/crystal.qemu](https://github.com/ch1c0t/crystal.qemu).

## Build

~~~sh
bundle install
shards install
bundle exec rake
~~~

## Run

~~~sh
./bin/alpine.agent boot
~~~

The current default ISO lookup checks
~/Downloads/ISOs/alpine-extended-3.24.2-x86_64.iso. When it is absent, the
agent falls back to regular, non-empty files under ./disks/ and QEMU attaches
those disk files. The default ISO and disk selection are intentionally simple
at this stage; explicit ISO and disk selection will be added separately.

After root login, the host alpine REPL starts immediately. Guest provisioning
runs in the background, so DNS, mirror discovery, or package installation
failures do not prevent entering or using the host REPL.

Provisioning enters each guest-console command separately and waits until a
new OCR frame ends with the root shell prompt before entering the next one.
OCR is restricted to the bottom-left screen quadrant containing the guest
console. The prompt detector tolerates whitespace, a misread tilde, and the
blinking cursor appearing as an underscore. This prevents prompt detection
from depending on full-screen BIOS text or an exact OCR rendering of the prompt.

The console input is intentionally restricted to lowercase letters, digits,
spaces, and hyphens:

1. setup-interfaces -ar configures the first available network interface with
   DHCP and restarts networking.
2. setup-apkrepos -1c configures Alpine main and community repositories.
3. apk add qemu-guest-agent qemu-guest-agent-openrc installs QEMU Guest Agent.
4. rc-update add qemu-guest-agent default enables the service.
5. rc-service qemu-guest-agent start starts the service.

After the guest agent connects, the bootstrap verifies that it can execute a
guest command. All remaining guest commands use the structured QEMU Guest
Agent execution API instead of simulated keyboard input.

The remaining provisioning installs font-terminus and kbd, then applies the
initial ter-132n Terminus console font.

The default Extended ISO boots diskless. Package installations and runlevel
changes made in that live guest are not persisted across reboots, so this
bootstrap runs again on each fresh ISO boot. Persistence through Alpine LBU
or a custom ISO is not configured yet.

The REPL provides:

- ocr — recognize text in the latest captured guest display frame.
- bootstrap — retry guest provisioning after a failure.
- font <height> — change the guest console font height in pixels. Supported
  heights are 12, 14, 16, 18, 20, 22, 24, 28, and 32. For example, font 16
  selects ter-116n, and font 32 selects ter-132n. Font changes are executed
  through QEMU Guest Agent.

If automatic provisioning fails, its error is written to the host log and the
host REPL stays available. Inspect the guest with ocr and retry with bootstrap.

Set ALPINE_AGENT_REPL_FOCUS=false to leave the current tmux client in the boot
pane. Switch to the REPL with: tmux switch-client -t alpine.

Set XEPHYR_LOG_LEVEL=DEBUG or TRACE for more diagnostics.
