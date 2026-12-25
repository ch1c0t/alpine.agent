# Compare a static Rust executable across Linux environments

This probe helps distinguish a general Linux/Alpine execution problem from
a failure specific to Crystal-compiled executables. It exercises process
startup, getcwd, procfs, /dev/urandom, Unix sockets, threads, monotonic
time, and fork/exec/wait. It also prints kernel, mount, process, and
shared-library mapping information.

It has no third-party Rust crate dependencies.

## 1. Put the probe in the shared directory

On the Debian host, from the repository root:

    mkdir -p ~/shared/alpine
    cp examples/alpine-runtime-probe.rs ~/shared/alpine/
    cp examples/build-alpine-runtime-probe.sh ~/shared/alpine/

## 2. Build it inside the stock Alpine 3.25 guest

Boot the stock ISO:

    ./bin/alpine.agent boot

In the Alpine guest console, build the executable:

    sh /mnt/shared/alpine/build-alpine-runtime-probe.sh

The script installs Alpine's Rust compiler and binutils, then builds
with -C target-feature=+crt-static. It rejects an ELF interpreter
or any DT_NEEDED shared-library entry and copies the executable to
/mnt/shared/alpine/alpine-runtime-probe.

Record the SHA-256 printed by the build script. Do not rebuild between
the three environment tests.

## 3. Run the exact same executable on the Debian host

On the host:

    cd ~/shared/alpine
    sha256sum alpine-runtime-probe
    ./alpine-runtime-probe > host.log 2>&1
    echo "exit=$?"
    (unset PWD; ./alpine-runtime-probe) > host-no-pwd.log 2>&1
    echo "exit=$?"

## 4. Run it in the stock Alpine guest

In the stock guest console:

    cp /mnt/shared/alpine/alpine-runtime-probe /tmp/
    chmod 755 /tmp/alpine-runtime-probe
    sha256sum /tmp/alpine-runtime-probe
    /tmp/alpine-runtime-probe > /mnt/shared/alpine/stock.log 2>&1
    echo "exit=$?"
    (cd / && unset PWD && /tmp/alpine-runtime-probe) \
      > /mnt/shared/alpine/stock-root-no-pwd.log 2>&1
    echo "exit=$?"

Copying to /tmp avoids any noexec behavior on the 9p shared mount.

## 5. Run it in the custom ISO guest

Shut down the stock guest and boot the custom ISO:

    ALPINE_AGENT_ISO="$HOME/shared/alpine/iso/output/alpine-20261224T182509Z-18469.iso" ./bin/alpine.agent boot

In the custom guest console, run the same commands as step 4, but
save the outputs as custom.log and custom-root-no-pwd.log.

Do not rebuild or replace the executable. Verify that the checksum
matches the host and stock-guest checksum.

## 6. Compare the results

On the host:

    grep -E '^\[FAIL\]|^All runtime|^.*runtime check' \
      ~/shared/alpine/*.log

Compare these fields between the logs:

- rustc_version, rustc_host, target_arch, crt_static
- current_dir, PWD, and the getcwd test
- kernel release, /etc/alpine-release, and uname
- Seccomp, NoNewPrivs, and CapEff
- relevant mount entries and shared-library mappings
- each [PASS] / [FAIL] runtime check

## Interpretation

- If the same checksum runs on the host and both guests, basic static
  Linux execution, threading, procfs, clocks, and tested syscalls work
  in the custom ISO. The remaining failure is more likely specific to
  Crystal's runtime or a syscall/initialization path this probe does
  not exercise.
- If it runs on the host and stock guest but fails in the custom guest,
  compare the kernel, process restrictions, mounts, cwd, and failed
  checks. That points to an ISO/runtime-environment difference.
- If it fails in all three environments, first inspect the build output
  and the exact failure before drawing conclusions.
- If it prints no alpine-runtime-probe v1 header, it failed before
  entering main; record the shell's exit status and message.

Do not use cmdd to launch this probe: the purpose is to test the
executable independently of the Crystal-based CMDD runner.
