def install_runtime_probe(
  &on_output : Symbol, String ->
) : Nil
  @runtime_probe_installer.install(&on_output)
end

def runtime_probe_log_path : String
  @runtime_probe_installer.log_path
end

def runtime_probe_binary_path : String
  @runtime_probe_installer.binary_path
end
