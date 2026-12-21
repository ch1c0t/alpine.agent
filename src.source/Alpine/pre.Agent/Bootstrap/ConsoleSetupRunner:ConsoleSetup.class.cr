@console : Alpine::Agent::Bootstrap::Console
@run : Alpine::Run
@package_cache : Alpine::PackageCache?

include RunSteps
include CacheVerification

def initialize(
  @console : Alpine::Agent::Bootstrap::Console,
  @run : Alpine::Run,
  @package_cache : Alpine::PackageCache?
)
end

def run : Nil
  Log.info do
    "Bootstrap stage 1/2: configure networking and start " +
      "QEMU Guest Agent through the console"
  end
  directory = @package_cache.try(&.guest_directory)
  Plan.console_steps(directory).each do |step|
    Log.info { "Running guest-console bootstrap step: #{step.command}" }
    execute_console_step(step.command, step.timeout)
    verify_cache(directory) if step.verify_shared_cache && directory
  end
end

def latest_ocr_text : String
  @console.latest_ocr_text
end
