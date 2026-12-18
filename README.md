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

Provisioning first runs setup-interfaces -ar to configure the first available
network interface with DHCP and restart networking. It then uses
setup-apkrepos -1c to configure Alpine main and community, installs
qemu-guest-agent and qemu-guest-agent-openrc, and enables and starts the
agent service. Once the QEMU Guest Agent connects, all further guest commands
use the structured QEMU Guest Agent execution API instead of simulated
keyboard input.

The remaining provisioning installs font-terminus and kbd, then applies the
initial ter-132n Terminus console font. The bootstrap command is the only
command typed into the guest console; it is deliberately short and uses no
absolute paths or shell quoting.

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
