BINARY = Alpine::Binary.new(
  name: "alpine-runtime-probe",
  repository: "https://github.com/ch1c0t/rust.alpine-runtime-probe.git",
  revision: "240415d4a10a7996fb5dd70cc894beb8ae86a2a1",
  target: "src/main.rs",
  install_path: "/usr/bin/alpine-runtime-probe"
)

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
  @log_path = @apk_installer.log_path(BINARY.name)
  @binary_path = BINARY.install_path
end

def install(&on_output : Symbol, String ->) : Nil
  @apk_installer.install(BINARY.name, BINARY, "0.1.0", &on_output)
end
