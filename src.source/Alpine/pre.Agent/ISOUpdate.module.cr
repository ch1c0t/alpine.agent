
def update_iso_source(
  source_path : String? = nil,
  &on_output : Symbol, String ->
) : String
  updater = Alpine::ISOSourceUpdater.new(
    @vm.shared_path, source_path
  )
  revision = updater.update { |output| yield(:stdout, output) }
  @iso_provisioner.install_builder(&on_output)
  revision
end
