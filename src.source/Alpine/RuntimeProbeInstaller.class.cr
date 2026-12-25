@apk_installer : APKInstaller
getter log_path : String
getter binary_path : String

def initialize(
  guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
  run : Alpine::Run,
  shared_path : String,
  apk_installer : APKInstaller? = nil
)
  @apk_installer = apk_installer ||
    APKInstaller.new(guest_agent, run, shared_path)
  @log_path = @apk_installer.log_path("alpine-runtime-probe")
  @binary_path = "/usr/bin/alpine-runtime-probe"
end

def install(&on_output : Symbol, String ->) : Nil
  @apk_installer.install(
    "alpine-runtime-probe",
    "ch1c0t/rust.alpine-runtime-probe",
    "0.1.0",
    &on_output
  )
end
