module SpecSupport
  def self.apk_installer(
    agent : Alpine::Agent::Bootstrap::GuestAgent,
    run : Alpine::Run,
    shared : String,
    cache : Alpine::PackageCache? = nil
  ) : Alpine::APKInstaller
    updater = FakeBinaryUpdater.new(agent, shared)
    Alpine::APKInstaller.new(agent, run, shared, cache, updater)
  end
end
