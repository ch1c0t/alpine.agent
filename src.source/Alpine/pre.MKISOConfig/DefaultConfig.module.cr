TEXT = <<-YAML
alpine:
  arch: x86_64
  branch: v3.25
  mirror: https://dl-cdn.alpinelinux.org/alpine
  packages:
    - qemu-guest-agent
    - qemu-guest-agent-openrc
    - font-terminus
    - kbd
  services:
    boot:
      - consolefont
    default:
      - qemu-guest-agent
  modules:
    - virtio_console

iso:
  tag: v3.25.1
  output_dir: ~/Downloads/ISOs
  filename: alpine-virt-qga-v3.25.1-x86_64.iso
  profile: virt
  hostname: alpine
  aports_repository: https://gitlab.alpinelinux.org/alpine/aports.git
  aports_branch: 3.25-stable
  checksum: true

state_dir: ~/.local/state/alpine.iso/runs
YAML
