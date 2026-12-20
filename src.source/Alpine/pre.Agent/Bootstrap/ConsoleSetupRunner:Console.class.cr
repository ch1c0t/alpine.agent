@console : Alpine::Agent::Bootstrap::Console
@run : Alpine::Run
@package_cache : Alpine::PackageCache?

def initialize(
  @console : Alpine::Agent::Bootstrap::Console,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?
)
end

# Stage 1: the guest console is the only available transport until QGA starts.
def run : Nil
  Log.info { "Bootstrap stage 1/2: configure networking and start QEMU Guest Agent through the console" }
  cache_directory = @package_cache.try(&.guest_directory)

  Plan.console_steps(cache_directory).each do |step|
    Log.info { "Running guest-console bootstrap step: #{step.command}" }
    execute_console_step(step.command, step.timeout)
    verify_guest_package_cache(cache_directory) if step.verify_shared_cache && cache_directory
  end
end

def latest_ocr_text : String
  @console.latest_ocr_text
end

private def verify_guest_package_cache(cache_directory : String) : Nil
  command = "ls -ld #{cache_directory}"
  Log.info { "Verifying that the guest can access the shared APK cache: #{cache_directory}" }
  execute_console_step(command, 30.seconds)
end

private def execute_console_step(command : String, timeout : Time::Span) : Nil
  @run.bootstrap_step(command) { @console.execute(command, timeout) }
end
