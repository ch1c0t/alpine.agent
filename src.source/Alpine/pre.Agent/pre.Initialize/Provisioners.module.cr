private def build_provisioners(
  guest_agent : Alpine::Agent::Bootstrap::GuestAgent
) : Tuple(CMDDProvisioner, ISOProvisioner, BinaryUpdater,
  RuntimeProbeInstaller)
  key = AgentSigningKey.new(Alpine::Run.state_directory)
  binary = BinaryUpdater.new(
    guest_agent, @package_cache, @vm.shared_path, key
  )
  apk = APKInstaller.new(
    guest_agent, @run, @vm.shared_path, @package_cache, binary
  )
  cmdd = CMDDProvisioner.new(
    guest_agent, @run, @package_cache, @vm.shared_path, apk
  )
  iso = ISOProvisioner.new(
    guest_agent, @run, @package_cache, @vm.shared_path, apk
  )
  probe = RuntimeProbeInstaller.new(
    guest_agent, @run, @vm.shared_path, apk
  )
  {cmdd, iso, binary, probe}
end
