def install_cmdd : Nil
  raise "Guest bootstrap must complete before cmdd" unless guest_provisioned?
  @cmdd_provisioner.install
end

def run_cmdd(commands_file : String) : Nil
  @cmdd_provisioner.run(commands_file)
end
