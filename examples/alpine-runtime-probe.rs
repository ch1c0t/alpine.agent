use std::env;
use std::fs::{self, File};
use std::io::{Read, Write};
use std::os::unix::net::UnixStream;
use std::process::Command;
use std::thread;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

fn section(name: &str) {
    println!("\n== {} ==", name);
}

fn check(name: &str, result: Result<(), String>, failures: &mut usize) {
    match result {
        Ok(()) => println!("[PASS] {}", name),
        Err(error) => {
            *failures += 1;
            println!("[FAIL] {}: {}", name, error);
        }
    }
}

fn read_text(path: &str) -> Option<String> {
    fs::read_to_string(path).ok()
}

fn print_os_information() {
    for path in ["/etc/os-release", "/etc/alpine-release"] {
        println!("--- {} ---", path);
        match read_text(path) {
            Some(value) => {
                for line in value.lines() {
                    if path.ends_with("alpine-release")
                        || line.starts_with("ID=")
                        || line.starts_with("VERSION_ID=")
                        || line.starts_with("PRETTY_NAME=")
                    {
                        println!("{}", line);
                    }
                }
            }
            None => println!("<unavailable>"),
        }
    }
    for path in [
        "/proc/sys/kernel/ostype",
        "/proc/sys/kernel/osrelease",
        "/proc/sys/kernel/version",
    ] {
        println!("{}={}", path, read_text(path)
            .unwrap_or_else(|| "<unavailable>".to_string()).trim());
    }
}

fn print_process_information() {
    println!("pid={}", std::process::id());
    println!("executable={:?}", env::current_exe());
    println!("PWD={:?}", env::var_os("PWD"));
    println!("HOME={:?}", env::var_os("HOME"));
    println!("PATH={:?}", env::var_os("PATH"));
    match env::current_dir() {
        Ok(path) => {
            println!("current_dir={}", path.display());
            if let Some(pwd) = env::var_os("PWD") {
                if std::path::PathBuf::from(pwd) != path {
                    println!("WARNING: PWD differs from getcwd()");
                }
            }
        }
        Err(error) => println!("current_dir_error={}", error),
    }

    if let Some(status) = read_text("/proc/self/status") {
        for line in status.lines() {
            if ["Name:", "State:", "Uid:", "Gid:", "Threads:",
                "NoNewPrivs:", "Seccomp:", "CapEff:"]
                .iter().any(|key| line.starts_with(key))
            {
                println!("{}", line);
            }
        }
    } else {
        println!("/proc/self/status=<unavailable>");
    }

    match fs::read_link("/proc/self/exe") {
        Ok(path) => println!("proc_self_exe={}", path.display()),
        Err(error) => println!("proc_self_exe_error={}", error),
    }
}

fn print_mount_information() {
    println!("--- relevant mounts ---");
    match read_text("/proc/self/mountinfo") {
        Some(contents) => {
            for line in contents.lines() {
                if line.contains(" / ") || line.contains(" /proc ")
                    || line.contains(" /mnt/shared ")
                {
                    println!("{}", line);
                }
            }
        }
        None => println!("/proc/self/mountinfo=<unavailable>"),
    }
}

fn print_shared_libraries() {
    println!("--- shared-library mappings ---");
    match read_text("/proc/self/maps") {
        Some(contents) => {
            let mut found = false;
            for line in contents.lines() {
                if line.contains(".so") || line.contains("ld-musl") {
                    println!("{}", line);
                    found = true;
                }
            }
            if !found {
                println!("<no shared-library mappings found>");
            }
        }
        None => println!("/proc/self/maps=<unavailable>"),
    }
}

fn test_current_directory() -> Result<(), String> {
    env::current_dir().map(|_| ()).map_err(|error| error.to_string())
}

fn test_procfs() -> Result<(), String> {
    let status = fs::read_to_string("/proc/self/status")
        .map_err(|error| error.to_string())?;
    if status.contains("Name:") {
        Ok(())
    } else {
        Err("status file did not contain Name".to_string())
    }
}

fn test_random_device() -> Result<(), String> {
    let mut file = File::open("/dev/urandom")
        .map_err(|error| error.to_string())?;
    let mut bytes = [0_u8; 32];
    file.read_exact(&mut bytes).map_err(|error| error.to_string())
}

fn test_unix_socket() -> Result<(), String> {
    let (mut left, mut right) = UnixStream::pair()
        .map_err(|error| error.to_string())?;
    let message = b"runtime-probe";
    left.write_all(message).map_err(|error| error.to_string())?;
    let mut received = [0_u8; 13];
    right.read_exact(&mut received).map_err(|error| error.to_string())?;
    if received == *message {
        Ok(())
    } else {
        Err("socketpair returned unexpected data".to_string())
    }
}

fn test_thread() -> Result<(), String> {
    let worker = thread::Builder::new()
        .name("runtime-probe".to_string())
        .spawn(|| thread::current().name().unwrap_or("unnamed").to_string())
        .map_err(|error| error.to_string())?;
    let name = worker.join().map_err(|_| "thread panicked".to_string())?;
    if name == "runtime-probe" {
        Ok(())
    } else {
        Err(format!("unexpected worker name: {}", name))
    }
}

fn test_clock() -> Result<(), String> {
    let start = Instant::now();
    thread::sleep(Duration::from_millis(2));
    if start.elapsed() >= Duration::from_millis(1) {
        Ok(())
    } else {
        Err("monotonic clock did not advance".to_string())
    }
}

fn test_process_execution() -> Result<(), String> {
    let status = Command::new("/bin/sh")
        .args(["-c", "exit 23"])
        .status()
        .map_err(|error| error.to_string())?;
    if status.code() == Some(23) {
        Ok(())
    } else {
        Err(format!("unexpected child status: {}", status))
    }
}

fn main() {
    println!("alpine-runtime-probe v1");
    println!("started_unix={:?}", SystemTime::now()
        .duration_since(UNIX_EPOCH).map(|value| value.as_secs()));
    println!("rustc_version={}", option_env!("RUSTC_VERSION").unwrap_or("unknown"));
    println!("rustc_host={}", option_env!("RUSTC_HOST").unwrap_or("unknown"));
    println!("target_os={}", env::consts::OS);
    println!("target_arch={}", env::consts::ARCH);
    println!("target_family={}", env::consts::FAMILY);
    println!("target_env_musl={}", cfg!(target_env = "musl"));
    println!("crt_static={}", cfg!(target_feature = "crt-static"));

    section("Operating system and kernel");
    print_os_information();
    match Command::new("uname").arg("-a").output() {
        Ok(output) => println!("uname={}", String::from_utf8_lossy(&output.stdout).trim()),
        Err(error) => println!("uname_error={}", error),
    }

    section("Process environment");
    print_process_information();
    print_mount_information();
    print_shared_libraries();

    section("Kernel and runtime interaction checks");
    let mut failures = 0;
    check("getcwd via std::env::current_dir", test_current_directory(), &mut failures);
    check("procfs read", test_procfs(), &mut failures);
    check("/dev/urandom read", test_random_device(), &mut failures);
    check("Unix socketpair read/write", test_unix_socket(), &mut failures);
    check("thread create/join", test_thread(), &mut failures);
    check("monotonic clock and sleep", test_clock(), &mut failures);
    check("fork/exec/wait via /bin/sh", test_process_execution(), &mut failures);

    section("Summary");
    if failures == 0 {
        println!("All runtime checks passed.");
    } else {
        println!("{} runtime check(s) failed.", failures);
        std::process::exit(2);
    }
}
