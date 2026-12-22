def bootstrap_cmdd : Bool
  return false unless guest_provisioned? || bootstrap
  install_cmdd
  true
end

def install_cmdd : Nil
  raise "Bootstrap required before cmdd" unless guest_provisioned?
  @cmdd_provisioner.install
end

def run_cmdd(commands_file : String) : Nil
  @cmdd_provisioner.run(commands_file)
end
