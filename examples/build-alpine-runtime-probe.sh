#!/bin/sh
set -eu

shared_dir=${1:-/mnt/shared/alpine}
source="$shared_dir/alpine-runtime-probe.rs"
output="/tmp/alpine-runtime-probe"
target="$shared_dir/alpine-runtime-probe"

if [ "$(uname -m)" != "x86_64" ]; then
  echo "Expected x86_64 guest; got $(uname -m)" >&2
  exit 1
fi

if [ ! -r "$source" ]; then
  echo "Rust source not found: $source" >&2
  exit 1
fi

apk add --no-cache rust binutils

rustc -vV
version="$(rustc --version)"
host="$(rustc -vV | sed -n 's/^host: //p')"

RUSTC_VERSION="$version" RUSTC_HOST="$host" \
  rustc --edition=2021 -C opt-level=1 \
  -C target-feature=+crt-static "$source" -o "$output"

if readelf -l "$output" | grep -q INTERP; then
  echo "ERROR: probe contains an ELF interpreter" >&2
  exit 1
fi

if readelf -d "$output" 2>/dev/null | grep -q NEEDED; then
  echo "ERROR: probe has dynamic library dependencies" >&2
  exit 1
fi

install -m 755 "$output" "$target"
echo "Static Rust probe created:"
readelf -h "$target" | grep -E 'Class:|Machine:'
sha256sum "$target"
echo "Run it from /tmp, not directly from the 9p mount."
