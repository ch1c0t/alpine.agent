
def update_iso_source(
  source_path : String? = nil,
  &on_output : String ->
) : String
  updater = Alpine::ISOSourceUpdater.new(
    @vm.shared_path, source_path
  )
  updater.update(&on_output)
end
