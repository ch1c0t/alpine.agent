ISO_ENV = "ALPINE_AGENT_ISO"
DEFAULT_ISO_FILENAME = "alpine-virt-3.25.1-x86_64.iso"

@vm : QEMU::VM
@interaction : QEMU::Interaction
@package_cache : Alpine::PackageCache?
@bootstrapper : Bootstrap
@cmdd_provisioner : CMDDProvisioner
@iso_provisioner : ISOProvisioner
@iso_build_mutex : Mutex
@iso_build_running = false

getter vm : QEMU::VM
getter interaction : QEMU::Interaction
getter run : Alpine::Run

def bootstrap : Bool
  @bootstrapper.call
end

def guest_provisioned? : Bool
  @bootstrapper.provisioned?
end

def guest_agent_ready? : Bool
  @bootstrapper.guest_agent_ready?
end

def validate_iso(
  config_path : String,
  &on_output : Symbol, String ->
) : Nil
  raise "An ISO build is already running" if iso_build_running?
  @iso_provisioner.validate(config_path, &on_output)
end

def start_iso_build(config_path : String) : Nil
  @iso_build_mutex.synchronize do
    raise "An ISO build is already running" if @iso_build_running
    @iso_build_running = true
  end

  log_path = File.join(@run.directory, "iso-build.log")
  begin
    File.write(log_path, "")
    Alpine::ISOBuildWindow.new(log_path).start
    spawn do
      begin
        File.open(log_path, "a") do |log|
          @iso_provisioner.build(config_path) do |stream, chunk|
            log << "[#{stream}] " << chunk
            log.flush
          end
          log << "\n[agent] ISO build completed.\n"
        end
      rescue error
        File.open(log_path, "a") do |log|
          log << "\n[agent] ISO build failed: #{error.message}\n"
        end
      ensure
        @iso_build_mutex.synchronize { @iso_build_running = false }
      end
    end
  rescue error
    @iso_build_mutex.synchronize { @iso_build_running = false }
    raise error
  end
end

private def iso_build_running? : Bool
  @iso_build_mutex.synchronize { @iso_build_running }
end

extend ISO
include Initialize
include Boot
include CMDDIntegration
include Terminate
