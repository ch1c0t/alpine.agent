# Agent-built guest tool APKs

The runtime probe, `cmdd`, and `alpine.iso` are installed only as
APKs built and signed by `alpine.agent`. Use `add NAME` to install a
package and `update NAME` to refresh its source and install the current
build. Both commands accept `runtime-probe`, `cmdd`, and `alpine.iso`.
Release assets, manually copied APKs, and public keys found in the shared
directory are ignored.

## Source and build

Each package operation refreshes the configured upstream `main` branch
on the Debian host, then stages an immutable source snapshot in the shared
directory. The signed APK cache is checked using source, build definition,
Agent key, version, and architecture. A valid hit is installed directly;
a miss builds, signs, verifies, caches, and installs the APK:

- `ch1c0t/rust.alpine-runtime-probe:main` — Rust, static musl build.
- `ch1c0t/cmdd:main` — Crystal and Shards, static build.
- `ch1c0t/alpine.iso:main` — Crystal, static build.

The guest compiles as the unprivileged `agent-build` user and checks
that the executable has no ELF interpreter or dynamic dependencies.
It then stages only the resulting executable under
`/run/alpine-agent/package-root/`. Source build scripts cannot read
or access the Agent signing key.

## Signing key boundary

The host creates one persistent RSA key pair with OpenSSL. The private
key is stored at:

- `$XDG_STATE_HOME/alpine.agent/keys/agent.rsa`, when XDG_STATE_HOME
  is an absolute path.
- `~/.local/state/alpine.agent/keys/agent.rsa` otherwise.

The key directory is mode `0700`; the private key is mode `0600`.
The public key is derived from the private key at startup. The private
key is not copied into the shared 9p directory, included in source
snapshots, passed in a shell command, or made available during
compilation.

After the build-completion marker is received, the host transfers the
private key directly through QEMU Guest Agent file I/O to
`/run/alpine-agent/private/agent.rsa`. The guest uses
`apk --sign-key ... mkpkg`, then verifies the resulting APK using an
isolated keyring containing only the Agent public key.

For installation, the guest creates a temporary keyring from the public
keys in `/etc/apk/keys/` and adds the Agent public key to it. The
`apk add` transaction uses this combined keyring, so Alpine repository
indexes remain verifiable while the local Agent-signed APK is trusted.
Installation disables network access with `--no-network` and marks
the local package as non-repository with `--force-non-repository`.
The Agent-only verification keyring and temporary combined keyring
are removed with the other signing material after success or failure.

The public key fingerprint is included in the cache identity and
manifest. Removing the private key or replacing it creates a new trust
identity and requires new packages to be built and signed. Back up the
host key securely; do not copy the private key into the VM or shared
directory.

## Signed APK cache

Agent-built APKs are stored under:

```text
shared/alpine/apk-cache/agent/
  <package>/<source-fingerprint>/<definition-fingerprint>/
  <key-fingerprint>/<version>/<architecture>/
```

Each package entry includes the signed APK, a manifest, and a SHA-256
checksum. The signed APK version embeds the full source revision and the full
build-definition fingerprint. A cache
hit requires all of the following:

- the expected package, version, source fingerprint, build definition,
  Agent key fingerprint, and guest architecture in the manifest;
- a matching SHA-256 checksum;
- a valid APK signature under the Agent-only keyring.

If any check fails, the source is refreshed and the package is rebuilt.
The old shared layout
`shared/alpine/apk-cache/v3.25/x86_64/` is used only for ordinary
Alpine repository packages such as build dependencies. Any tool APKs
or keys copied into that directory are ignored.

## Alpine repository packages

Compiler toolchains and dependencies are still installed from the
configured Alpine repositories. Their signatures are verified using
Alpine's normal trusted keys, and the existing shared package archive
cache remains enabled. Only the three managed guest tools use the
Agent signing key.
