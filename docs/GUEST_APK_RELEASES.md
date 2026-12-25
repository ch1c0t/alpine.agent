# Optional prebuilt guest APK cache

`alpine.agent` no longer depends on GitHub Releases to install the
runtime probe, cmdd, or alpine.iso. On each install it looks for a
signed x86_64 APK and its matching public key in the shared APK cache.
When either file is missing, it fetches the project's current `main`
branch on the host and builds a static executable inside the guest.

## Shared cache layout

For the default Alpine 3.25 x86_64 guest, the directory is:

```text
shared/alpine/apk-cache/v3.25/x86_64/
```

Optional prebuilt assets use these exact names:

| Tool | APK | Public key |
|---|---|---|
| Runtime probe | `alpine-runtime-probe-x86_64.apk` | `alpine-runtime-probe.rsa.pub` |
| cmdd | `cmdd-x86_64.apk` | `cmdd.rsa.pub` |
| alpine.iso | `alpine-iso-x86_64.apk` | `alpine-iso.rsa.pub` |

Copy each APK and its matching key into that directory as a pair.
The agent ignores an incomplete pair and takes the source-build path.
APK signature verification remains enabled; do not substitute a key
from a different build or publish a private signing key.

## Publishing optional APKs

Each package repository has an APK workflow that builds an APK and
publishes the APK plus its public key on a tag. The release-preparation
pull requests are:

- [rust.alpine-runtime-probe #3](https://github.com/ch1c0t/rust.alpine-runtime-probe/pull/3)
- [cmdd #5](https://github.com/ch1c0t/cmdd/pull/5)
- [alpine.iso #9](https://github.com/ch1c0t/alpine.iso/pull/9)

After merging the relevant PR, create an annotated `v0.1.0` tag on
the merged `main` branch and push it. For example:

```sh
git clone https://github.com/ch1c0t/cmdd.git
cd cmdd
git switch main
git pull --ff-only origin main
git tag -a v0.1.0 -m "Release v0.1.0"
git push origin v0.1.0
```

Repeat for the other package repositories. Check that the resulting
GitHub Release contains both expected assets listed above, then copy
them to the shared cache directory.

## Source-build fallback

Without a complete cached APK/key pair, the agent refreshes these
branches on the Debian host:

- `https://github.com/ch1c0t/rust.alpine-runtime-probe.git` —
  `main`, compiled with Alpine's `rustc`.
- `https://github.com/ch1c0t/cmdd.git` — `main`, compiled with
  Crystal and Shards.
- `https://github.com/ch1c0t/alpine.iso.git` — `main`, compiled
  with Crystal.

The host stages an immutable source snapshot in
`shared/alpine/bin/sources/<tool>/<fingerprint>/`. The guest builds
and verifies a statically linked executable, then stores it under
`shared/alpine/bin/<tool>/<fingerprint>/<architecture>/`. The
manifest includes the source fingerprint, build definition,
compiler version, and architecture. An unchanged source/toolchain
reuses the cached executable.

The shared APK cache also stores compiler packages, so a later
source build can reuse Crystal, Rust, Shards, and their dependencies.
The host needs Git; it does not need the guest compilers.
