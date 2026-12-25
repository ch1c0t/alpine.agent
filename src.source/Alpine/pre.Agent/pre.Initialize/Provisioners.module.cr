private def initialize_provisioners(
  guest_agent : Alpine::Agent::Bootstrap::GuestAgent
) : Nil
  @apk_installer = APKInstaller.new(
    guest_agent, @run, @vm.shared_path, @package_cache
  )
  @cmdd_provisioner = CMDDProvisioner.new(
    guest_agent, @run, @package_cache, @vm.shared_path, @apk_installer
  )
  @iso_provisioner = ISOProvisioner.new(
    guest_agent, @run, @package_cache, @vm.shared_path, @apk_installer
  )
  @binary_updater = BinaryUpdater.new(
    guest_agent, @package_cache, @vm.shared_path
  )
  @runtime_probe_installer = RuntimeProbeInstaller.new(
    guest_agent, @run, @vm.shared_path, @apk_installer
  )
end
