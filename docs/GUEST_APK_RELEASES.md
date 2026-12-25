# Releasing the guest APK dependencies

The Agent installs three tools from versioned GitHub Release assets:

| Package | Source repository | Release tag | APK asset |
|---|---|---|---|
| Runtime probe | [rust.alpine-runtime-probe](https://github.com/ch1c0t/rust.alpine-runtime-probe) | v0.1.0 | alpine-runtime-probe-x86_64.apk |
| Command runner | [cmdd](https://github.com/ch1c0t/cmdd) | v0.1.0 | cmdd-x86_64.apk |
| ISO builder | [alpine.iso](https://github.com/ch1c0t/alpine.iso) | v0.1.0 | alpine-iso-x86_64.apk |

The Agent installer also downloads the matching public signing key
named <package>.rsa.pub from each release.

## Required order for the first release

The package implementation PRs have already been merged:
[rust.alpine-runtime-probe #2](https://github.com/ch1c0t/rust.alpine-runtime-probe/pull/2),
[cmdd #4](https://github.com/ch1c0t/cmdd/pull/4), and
[alpine.iso #8](https://github.com/ch1c0t/alpine.iso/pull/8).

Before creating the first tags, merge the follow-up PRs that document
the release process and publish the public signing keys:

1. [rust.alpine-runtime-probe #3](https://github.com/ch1c0t/rust.alpine-runtime-probe/pull/3).
2. [cmdd #5](https://github.com/ch1c0t/cmdd/pull/5).
3. [alpine.iso #9](https://github.com/ch1c0t/alpine.iso/pull/9).
4. Create and push the v0.1.0 tag in each package repository.
5. Wait for each APK workflow to succeed and verify that its GitHub
   Release contains both the APK and its .rsa.pub file.
6. Then merge [alpine.agent PR #32](https://github.com/ch1c0t/alpine.agent/pull/32).

The three package releases are independent, so their merge and tag
operations can be performed in any order. The Agent integration is
last because its release URLs must exist before the guest can install
the packages.

## Merge the package PRs

The PRs can be merged in GitHub, or with GitHub CLI:

~~~sh
gh pr merge 2 --repo ch1c0t/rust.alpine-runtime-probe --merge
gh pr merge 4 --repo ch1c0t/cmdd --merge
gh pr merge 8 --repo ch1c0t/alpine.iso --merge
~~~

Make sure each PR's CI and APK checks are green before merging.

## Tag each merged package

For each package repository, update the local main branch to the
merged commit, create the annotated tag, and push it. For example:

~~~sh
git clone https://github.com/ch1c0t/rust.alpine-runtime-probe.git
cd rust.alpine-runtime-probe
git switch main
git pull --ff-only origin main
git tag -a v0.1.0 -m "Release v0.1.0"
git push origin v0.1.0
~~~

Repeat the same steps for the other repositories, changing the clone
URL and directory:

- https://github.com/ch1c0t/cmdd.git
- https://github.com/ch1c0t/alpine.iso.git

Run the tag commands only after the relevant PR is merged. The tag
must identify the reviewed commit on main, not an unmerged feature
branch. Do not force-push or move a published tag.

## Verify each release

Pushing a v* tag triggers that repository's APK workflow.
It builds the APK in Alpine 3.25, installs and tests it, then creates
a GitHub Release. The release workflow publishes two assets:

1. The signed x86_64 APK.
2. The public signing key that matches that APK.

Open each release and check that both assets are present:

- [Runtime probe v0.1.0](https://github.com/ch1c0t/rust.alpine-runtime-probe/releases/tag/v0.1.0)
- [cmdd v0.1.0](https://github.com/ch1c0t/cmdd/releases/tag/v0.1.0)
- [alpine.iso v0.1.0](https://github.com/ch1c0t/alpine.iso/releases/tag/v0.1.0)

Do not merge the Agent PR while any required release is missing or
its APK workflow has failed.

## Why merge, tag, and publish both files?

The version in each package's packaging/APKBUILD is 0.1.0. The Agent
installer uses that version to construct the GitHub Release URL with
the v prefix. The tag therefore has to be exactly v0.1.0; a tag on
an unmerged commit or a differently named tag will not satisfy the
configured URL.

A successful pull-request check uploads a run-scoped Actions artifact.
That artifact is useful for CI inspection, but it is not the stable
release URL the guest installer uses. The pushed tag runs the release
workflow on the merged commit and publishes durable assets.

The APK is signed by the key generated during that tagged build.
The installer downloads the matching public key, installs it into
/etc/apk/keys, and then asks APK to install the remote package.
APK signature verification stays enabled. Publishing only the APK,
or publishing a public key from a different build, would make this
installation fail verification.

The private signing key remains in the CI environment and must never
be attached to a release or committed to the repository.

For package-specific build and release details, see each package's
docs/APK_RELEASE.md.
