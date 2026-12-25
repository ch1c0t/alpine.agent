private def build_provisioners(
  guest_agent : Alpine::Agent::Bootstrap::GuestAgent
) : Tuple(CMDDProvisioner, ISOProvisioner, BinaryUpdater,
  RuntimeProbeInstaller)
  apk = APKInstaller.new(
    guest_agent, @run, @vm.shared_path, @package_cache
  )
  cmdd = CMDDProvisioner.new(
    guest_agent, @run, @package_cache, @vm.shared_path, apk
  )
  iso = ISOProvisioner.new(
    guest_agent, @run, @package_cache, @vm.shared_path, apk
  )
  binary = BinaryUpdater.new(
    guest_agent, @package_cache, @vm.shared_path
  )
  probe = RuntimeProbeInstaller.new(
    guest_agent, @run, @vm.shared_path, apk
  )
  {cmdd, iso, binary, probe}
end
